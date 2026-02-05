# debug_admin.exs
alias Ashflow.Accounts.User
alias Ashflow.Support.Ticket

IO.puts "Checking User Resource..."
extensions = Ash.Resource.Info.extensions(User)
IO.inspect(extensions, label: "Extensions")

if AshAdmin.Resource in extensions do
  IO.puts "AshAdmin.Resource is present on User."
  # Try to read some admin config
  # Note: Since I used table_columns, let's see if we can read it.
  # The DSL might store it in a specific path.
  # Based on the source code I read earlier:
  # Spark.Dsl.Extension.get_opt(resource, [:admin], :table_columns, nil, true)
  
  columns = Spark.Dsl.Extension.get_opt(User, [:admin], :table_columns, nil, true)
  IO.inspect(columns, label: "User Table Columns")
else
  IO.puts "ERROR: AshAdmin.Resource is NOT present on User."
end

IO.puts "\nChecking Ticket Resource..."
extensions = Ash.Resource.Info.extensions(Ticket)
IO.inspect(extensions, label: "Extensions")

if AshAdmin.Resource in extensions do
  IO.puts "AshAdmin.Resource is present on Ticket."
  columns = Spark.Dsl.Extension.get_opt(Ticket, [:admin], :table_columns, nil, true)
  IO.inspect(columns, label: "Ticket Table Columns")
else
  IO.puts "ERROR: AshAdmin.Resource is NOT present on Ticket."
end
