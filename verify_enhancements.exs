# verify_enhancements.exs
alias Ashflow.Accounts.User
alias Ashflow.Support.Ticket
require Ash.Query

# Helper to get/create user
get_or_create_user = fn email, role ->
  case Ash.read_one(Ash.Query.filter(User, email == ^email)) do
    {:ok, user} when not is_nil(user) -> user
    _ ->
      User
      |> Ash.Changeset.for_create(:register_with_password, %{
        email: email, password: "password123", password_confirmation: "password123", name: "#{role} User", role: role
      })
      |> Ash.create!()
  end
end

admin = get_or_create_user.("admin_tester@example.com", :admin)
rep = get_or_create_user.("rep_tester@example.com", :representative)
user = get_or_create_user.("normal_tester@example.com", :user)

IO.puts "\n--- Verifying Ticket Close (Representative) ---"
ticket = 
  Ticket
  |> Ash.Changeset.for_create(:create, %{subject: "To be closed", priority: :low, status: :open, opener_id: user.id})
  |> Ash.create!(actor: user)

IO.puts "Ticket created: #{ticket.id} (Status: #{ticket.status})"

updated_ticket = 
  ticket
  |> Ash.Changeset.for_update(:close, %{})
  |> Ash.update!(actor: rep)

if updated_ticket.status == :closed do
  IO.puts "SUCCESS: Representative closed the ticket."
else
  IO.puts "FAILURE: Ticket status is #{updated_ticket.status}"
end

IO.puts "\n--- Verifying Ticket Delete (Admin) ---"
ticket_to_delete = 
  Ticket
  |> Ash.Changeset.for_create(:create, %{subject: "To be deleted", priority: :low, status: :open, opener_id: user.id})
  |> Ash.create!(actor: user)

Ash.destroy!(ticket_to_delete, actor: admin)
IO.puts "SUCCESS: Admin deleted the ticket."

IO.puts "\n--- Verifying User Delete (Admin) ---"
user_to_delete = get_or_create_user.("tobe_deleted@example.com", :user)
Ash.destroy!(user_to_delete, actor: admin)

# Verify deletion
IO.puts "Checking if user exists..."
case Ash.get(User, user_to_delete.id) do
  {:ok, nil} -> IO.puts "SUCCESS: Admin deleted the user (Ash.get returned nil)."
  {:ok, user} -> 
    IO.puts "FAILURE: User still exists according to Ash.get: #{inspect(user)}"
    # Check directly in Repo
    case Ashflow.Repo.get(User, user_to_delete.id) do
       nil -> IO.puts "STRANGE: Repo says nil, but Ash says found."
       _ -> IO.puts "CONFIRMED: User is present in DB."
    end
  {:error, %Ash.Error.Query.NotFound{}} -> IO.puts "SUCCESS: Admin deleted the user (Ash.get returned NotFound)."
  {:error, error} -> IO.puts "ERROR: Ash.get failed with #{inspect(error)}"
end
