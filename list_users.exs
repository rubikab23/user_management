# list_users.exs
require Ash.Query

IO.puts("Listing Users in DB:")
Ashflow.Accounts.User
|> Ash.Query.load([:email])
|> Ashflow.Accounts.read!()
|> Enum.each(fn user ->
  IO.puts(" - ID: #{user.id}, Email: '#{user.email}'")
end)
