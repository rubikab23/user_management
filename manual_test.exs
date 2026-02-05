# manual_test.exs

# 1. Create a user (if you don't have one)
# We use `!` to raise error if it fails
user = Ashflow.Accounts.User
|> Ash.Changeset.for_create(:register_with_password, %{
  email: "test_#{System.unique_integer()}@example.com",
  password: "password123",
  password_confirmation: "password123",
  name: "Manual Tester"
})
|> Ash.create!()

IO.puts("\nCreated User: #{user.email}")

# 2. Open a ticket for this user
Ashflow.Support.Ticket
|> Ash.Changeset.for_create(:create, %{
  subject: "My Issue",
  priority: :high,
  opener_id: user.id
})
|> Ash.create!()

IO.puts("Created an OPEN ticket")

# 3. Open another ticket
Ashflow.Support.Ticket
|> Ash.Changeset.for_create(:create, %{
  subject: "My Issue 2",
  priority: :low,
  opener_id: user.id
})
|> Ash.create!()
IO.puts("Created another OPEN ticket")

# 4. Open a CLOSED ticket (should not be counted)
Ashflow.Support.Ticket
|> Ash.Changeset.for_create(:create, %{
  subject: "Resolved Issue",
  status: :closed,
  priority: :low,
  opener_id: user.id
})
|> Ash.create!()
IO.puts("Created a CLOSED ticket")

# 5. Load the aggregate for the user
# IMPORTANT: Pass the "actor" to satisfy the policies you have on Ticket resource
user_with_counts = Ash.load!(user, [:open_tickets], actor: user)

IO.puts("\n--- Results ---")
IO.puts("Open Tickets Count: #{user_with_counts.open_tickets}")

if user_with_counts.open_tickets == 2 do
  IO.puts("SUCCESS! Expected 2 open tickets.")
else
  IO.puts("FAILURE! Expected 2 open tickets.")
end
