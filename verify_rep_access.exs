
# Script to verify Representative Access
alias Ashflow.Accounts.User
alias Ashflow.Support.Ticket

require Ash.Query

IO.puts("--- Setting up users ---")

suffix = :crypto.strong_rand_bytes(4) |> Base.encode16()

# 1. Create a Customer
customer =
  User
  |> Ash.Changeset.for_create(:create, %{email: "customer_#{suffix}@example.com", role: :user})
  |> Ash.Changeset.force_change_attribute(:hashed_password, "hashed_password")
  |> Ash.create!()

IO.puts("Created Customer: #{customer.email}")

# 2. Create a Representative
rep =
  User
  |> Ash.Changeset.for_create(:create, %{email: "rep_#{suffix}@example.com", role: :representative})
  |> Ash.Changeset.force_change_attribute(:hashed_password, "hashed_password")
  |> Ash.create!()

IO.puts("Created Representative: #{rep.email}")

# 3. Create an Outsider
outsider =
  User
  |> Ash.Changeset.for_create(:create, %{email: "outsider_#{suffix}@example.com", role: :user})
  |> Ash.Changeset.force_change_attribute(:hashed_password, "hashed_password")
  |> Ash.create!()

IO.puts("Created Outsider: #{outsider.email}")


IO.puts("\n--- Creating Ticket ---")
# Customer creates a ticket
ticket =
  Ticket
  |> Ash.Changeset.for_create(:create, %{subject: "My Printer is broken", priority: :high, opener_id: customer.id}, actor: customer)
  |> Ash.create!()

IO.puts("Ticket created by customer: #{ticket.id}")


IO.puts("\n--- Verifying Access ---")

# 1. Can Customer see their own ticket?
try do
  Ticket
  |> Ash.Query.filter(id == ^ticket.id)
  |> Ash.read_one!(actor: customer)
  IO.puts("✅ Customer CAN see their own ticket.")
rescue
  _ -> IO.puts("❌ Customer CANNOT see their own ticket (Unexpected).")
end

# 2. Can Outsider see the ticket?
try do
  Ticket
  |> Ash.Query.filter(id == ^ticket.id)
  |> Ash.read_one!(actor: outsider)
  IO.puts("❌ Outsider CAN see the ticket (Security Flaw!).")
rescue
  _ -> IO.puts("✅ Outsider correctly BLOCKED from seeing ticket.")
end

# 3. Can Representative see the ticket (unassigned)?
try do
  Ticket
  |> Ash.Query.filter(id == ^ticket.id)
  |> Ash.read_one!(actor: rep)
  IO.puts("✅ Representative CAN view the unassigned ticket.")
rescue
  e -> 
    IO.puts("❌ Representative CANNOT view the ticket.")
    IO.inspect(e)
end
