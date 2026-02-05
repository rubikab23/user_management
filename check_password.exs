# check_password.exs
require Ash.Query

IO.puts("Checking User Passwords:")
Ashflow.Accounts.User
|> Ash.Query.load([:email, :hashed_password])
|> Ashflow.Accounts.read!()
|> Enum.each(fn user ->
  has_pw = if user.hashed_password, do: "YES", else: "NO"
  IO.puts(" - Email: '#{user.email}', Has Password: #{has_pw}")
end)
