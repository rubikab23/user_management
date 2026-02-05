# verify_public_registration.exs
Mix.Task.run("app.start")
alias Ashflow.Accounts.User

IO.puts("Attempting to register user with NO actor...")

try do
  User
  |> Ash.Changeset.for_create(:register_with_password, %{
    email: "public_user_#{System.unique_integer()}@example.com",
    password: "password123",
    password_confirmation: "password123",
    name: "Public User"
  })
  |> Ash.create!(actor: nil)
  
  IO.puts("SUCCESS: User created without actor.")
rescue
  e -> 
    IO.puts("FAILURE: #{inspect(e)}")
end
