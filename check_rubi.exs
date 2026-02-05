# check_rubi.exs
require Ash.Query

email = "rubi@gmail.com"
IO.puts("Inspecting user: #{email}")

query =
  Ashflow.Accounts.User
  |> Ash.Query.filter(email == ^email)
  |> Ash.Query.load([:email, :hashed_password])

case Ashflow.Accounts.read_one(query) do
  {:ok, user} when not is_nil(user) ->
    IO.puts("✅ User FOUND")
    IO.puts("ID: #{user.id}")
    IO.puts("Email: #{user.email}")
    IO.puts("Hashed Password Present: #{if user.hashed_password, do: "YES", else: "NO"}")
    IO.puts("Created At: #{user.inserted_at}")
    IO.puts("Updated At: #{user.updated_at}")
  _ ->
    IO.puts("❌ User NOT FOUND")
end
