# reproduce_user_creation.exs
Mix.Task.run("app.start")
alias Ashflow.Accounts.User

# 1. Get an existing user (actor)
actor = Ash.read_one!(Ash.Query.limit(User, 1))
IO.puts("Actor: #{actor.email}")

# 2. Try to create a new user using register_with_password AS the actor
IO.puts("Attempting to create user as actor...")

try do
  User
  |> Ash.Changeset.for_create(:register_with_password, %{
    email: "newuser_#{System.unique_integer()}@example.com",
    password: "password123",
    password_confirmation: "password123",
    name: "New User"
  })
  |> Ash.create!(actor: actor)
  
  IO.puts("SUCCESS: User created.")
rescue
  e -> 
    IO.puts("FAILURE: #{inspect(e)}")
end
