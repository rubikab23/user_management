
alias Ashflow.Accounts.User

if Ash.read!(User) == [] do
  User
  |> Ash.Changeset.for_create(:register_with_password, %{
    email: "user@example.com",
    password: "password123",
    password_confirmation: "password123",
    name: "Demo User"
  })
  |> Ash.create!()
  IO.puts("Created user: user@example.com / password123")
else
  IO.puts("User already exists")
end
