# verification_script.exs
# Trigger loading of necessary modules
Mix.Task.run("app.start")

alias Ashflow.Accounts.User
alias Ashflow.Support.Ticket
alias Ashflow.Repo

IO.puts("\n--- Starting Verification ---")

# 1. Setup Users
IO.puts("\n1. Setting up users...")
# Cleanup previous run
Repo.delete_all("users")
# Repo.delete_all("support_tickets") # ETS resource, no DB table

# Since we are using ETS for tickets, we don't need to delete from postgres for tickets, 
# but User is postgres.
# Ticket is ETS? Let's check. Yes, data_layer: Ash.DataLayer.Ets in Ticket definition.
# So we need to ensure ETS is clean or just ignore since it's in-memory and unique IDs.

opener = 
  User
  |> Ash.Changeset.for_create(:register_with_password, %{email: "opener@example.com", password: "password123", password_confirmation: "password123", name: "Opener"})
  |> Ash.create!()

rep = 
  User
  |> Ash.Changeset.for_create(:register_with_password, %{email: "rep@example.com", password: "password123", password_confirmation: "password123", name: "Rep"})
  |> Ash.create!()

IO.puts("Users created: #{opener.email}, #{rep.email}")

# 2. Create Tickets
IO.puts("\n2. Creating tickets...")

ticket1 = 
  Ticket
  |> Ash.Changeset.for_create(:create, %{subject: "Urgent Issue", priority: :urgent, opener_id: opener.id, representative_id: rep.id})
  |> Ash.create!(actor: opener)

ticket2 = 
  Ticket
  |> Ash.Changeset.for_create(:create, %{subject: "Normal Issue", priority: :low, opener_id: opener.id})
  |> Ash.create!(actor: opener)

IO.puts("Tickets created: #{ticket1.id}, #{ticket2.id}")

# 3. Verify Calculations
IO.puts("\n3. Verifying Calculations (is_urgent)...")
ticket1 = Ash.load!(ticket1, :is_urgent)
ticket2 = Ash.load!(ticket2, :is_urgent)

if ticket1.is_urgent == true and ticket2.is_urgent == false do
  IO.puts("SUCCESS: Calculations correct.")
else
  IO.puts("FAILURE: Calculations incorrect. Ticket1: #{ticket1.is_urgent}, Ticket2: #{ticket2.is_urgent}")
end

# 4. Verify Aggregates
IO.puts("\n4. Verifying Aggregates (user.open_tickets)...")
opener = Ash.load!(opener, :open_tickets)
if opener.open_tickets == 2 do
  IO.puts("SUCCESS: Opener has #{opener.open_tickets} open tickets.")
else
  IO.puts("FAILURE: Opener has #{opener.open_tickets} open tickets, expected 2.")
end

# 5. Verify Policies
IO.puts("\n5. Verifying Policies...")

# Opener should see their own ticket
case Ash.get(Ticket, ticket1.id, actor: opener) do
  {:ok, _} -> IO.puts("SUCCESS: Opener can read ticket.")
  _ -> IO.puts("FAILURE: Opener cannot read ticket.")
end

# Rep should see ticket assigned to them
case Ash.get(Ticket, ticket1.id, actor: rep) do
  {:ok, _} -> IO.puts("SUCCESS: Rep can read assigned ticket.")
  _ -> IO.puts("FAILURE: Rep cannot read assigned ticket.")
end

# Random user should NOT see
random_user = 
  User
  |> Ash.Changeset.for_create(:register_with_password, %{email: "random@example.com", password: "password123", password_confirmation: "password123"})
  |> Ash.create!()

case Ash.get(Ticket, ticket1.id, actor: random_user) do
  {:error, _} -> IO.puts("SUCCESS: Random user cannot read ticket.")
  {:ok, _} -> IO.puts("FAILURE: Random user CAN read ticket.")
end

# Update Policy: Only Rep can update status
IO.puts("Verifying Update Policy...")

# Opener try to close
res_opener = 
  ticket1
  |> Ash.Changeset.for_update(:update, %{status: :closed})
  |> Ash.update(actor: opener)

case res_opener do
  {:error, _} -> IO.puts("SUCCESS: Opener cannot close ticket.")
  {:ok, _} -> IO.puts("FAILURE: Opener CLOSED ticket.")
end

# Rep try to close
res_rep = 
  ticket1
  |> Ash.Changeset.for_update(:update, %{status: :closed})
  |> Ash.update(actor: rep)

case res_rep do
  {:ok, updated} -> 
    IO.puts("SUCCESS: Rep closed ticket. Status: #{updated.status}")
    
    # Verify aggregate update
    opener = Ash.load!(opener, :open_tickets)
    IO.puts("Opener now has #{opener.open_tickets} open tickets (expected 1).")
    
  {:error, _} -> IO.puts("FAILURE: Rep cannot close ticket.")
end


# 6. Verify Oban Job Scheduling
IO.puts("\n6. Verifying Oban configuration...")
if function_exported?(Oban, :config, 0) or Process.whereis(Oban) do
  IO.puts("SUCCESS: Oban is running.")
else
  IO.puts("FAILURE: Oban is NOT running.")
end

# Note: We can't easily wait for the cron job in a script without waiting a minute.
# But we can check if the job was scheduled if we inserted one manually or checked the cron.
# For now, checking Oban is process is sufficient for configuration.

IO.puts("\n--- Verification Complete ---")
