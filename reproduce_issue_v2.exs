# reproduce_issue_v2.exs
alias Ashflow.Accounts
alias Ashflow.Accounts.User

email_base = "user_#{System.unique_integer()}"
email = "#{email_base}@EXAMPLE.com"
email_lower = String.downcase(email)
password = "Password123!"

IO.puts("\n--- Setup: Registering User ---")
try do
  user =
    User
    |> Ash.Changeset.for_create(:register_with_password, %{email: email, password: password, password_confirmation: password})
    |> Accounts.create!()

  IO.puts("User registered: #{user.email} (ID: #{user.id})")

  IO.puts("\n--- Test 1: Login with EXACT credentials ---")
  case Ash.Query.for_read(User, :sign_in_with_password, %{email: email, password: password})
       |> Accounts.read_one() do
    {:ok, _} -> IO.puts("✅ Success")
    {:error, e} -> IO.puts("❌ Failed: #{inspect(e)}")
    nil -> IO.puts("❌ Returned nil")
  end

  IO.puts("\n--- Test 2: Login with LOWERCASE email (should work due to ci_string) ---")
  case Ash.Query.for_read(User, :sign_in_with_password, %{email: email_lower, password: password})
       |> Accounts.read_one() do
    {:ok, _} -> IO.puts("✅ Success")
    {:error, e} -> IO.puts("❌ Failed: #{inspect(e)}")
    nil -> IO.puts("❌ Returned nil")
  end

  IO.puts("\n--- Test 3: Login with WRONG password ---")
  case Ash.Query.for_read(User, :sign_in_with_password, %{email: email, password: "WrongPassword"})
       |> Accounts.read_one() do
    {:ok, _} -> IO.puts("❌ Unexpected Success (Should fail)")
    {:error, _} -> IO.puts("✅ Correctly Failed")
    nil -> IO.puts("✅ Correctly Returned nil (or error)") # AshReadOne returns nil or raises? Action usually returns result or error.
                                                       # read_one returns {:ok, record} | {:error, ...} | nil
  end

  IO.puts("\n--- Test 4: Check Strategy Configuration ---")
  # Inspect if the strategy is actually loaded
  strategies = AshAuthentication.Info.strategies(User)
  IO.inspect(strategies, label: "Strategies")

rescue
  e ->
    IO.puts("EXCEPTION:")
    IO.inspect(e)
end
