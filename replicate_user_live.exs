
# replicate_user_live.exs
require Ash.Query

# 1. Simulate finding a current user (like UserLive does)
current_user = 
  case Ash.read_one(Ash.Query.limit(Ashflow.Accounts.User, 1)) do
    {:ok, user} when not is_nil(user) -> user
    _ -> nil
  end

IO.inspect(current_user, label: "Current User found")

# 2. Simulate the main query in UserLive
try do
  users = Ash.read!(Ash.Query.load(Ashflow.Accounts.User, [:open_tickets]), actor: current_user)
  IO.puts("Successfully loaded #{length(users)} users.")
  
  first = List.first(users)
  if first do
    IO.inspect(first.open_tickets, label: "First user open_tickets")
  end

rescue
  e -> 
    IO.puts("ERROR OCCURRED:")
    IO.inspect(e)
end
