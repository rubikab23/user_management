# reset_user.exs
alias Ashflow.Accounts
alias Ashflow.Accounts.User

email = "rubi@gmail.com"
password = "Password123!"

IO.puts("--- Resetting User #{email} ---")

# 1. Start a transaction (implicit via Ash usually, but we do manual steps)
require Ash.Query

# Find existing
query =
  User
  |> Ash.Query.filter(email == ^email)

case Accounts.read_one(query) do
  {:ok, user} when not is_nil(user) ->
    IO.puts("User found. Deleting...")
    # Using destroy default action
    Ash.destroy!(user)
    IO.puts("User deleted.")

  _ ->
    IO.puts("User not found (or error). Proceeding to create.")
end

# Create proper user
IO.puts("Creating user with known password...")
user =
  User
  |> Ash.Changeset.for_create(:register_with_password, %{
    email: email,
    password: password,
    password_confirmation: password
  })
  |> Accounts.create!()

IO.puts("User created successfully!")
IO.puts("Email: #{user.email}")
IO.puts("Password: #{password}")
IO.puts("ID: #{user.id}")
