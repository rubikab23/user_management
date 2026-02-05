# reproduce_issue_v3.exs
alias Ashflow.Accounts
alias Ashflow.Accounts.User

password = "Password123!"

IO.puts("\n--- Test 5: Whitespace Sensitivity ---")

# Case A: User registers with whitespace (accidental copy-paste), tries to login without.
email_spaced = "  spaced_#{System.unique_integer()}@example.com  "
email_trimmed = String.trim(email_spaced)

IO.puts("Registering with: '#{email_spaced}'")
try do
  User
  |> Ash.Changeset.for_create(:register_with_password, %{email: email_spaced, password: password, password_confirmation: password})
  |> Accounts.create!()
  IO.puts("Registered successfully.")
rescue
  e -> IO.puts("Registration failed: #{inspect(e)}")
end

IO.puts("Attempting login with TRIMMED: '#{email_trimmed}'")
case Ash.Query.for_read(User, :sign_in_with_password, %{email: email_trimmed, password: password})
     |> Accounts.read_one() do
  {:ok, _} -> IO.puts("✅ Login Success (System automatically trims?)")
  nil -> IO.puts("❌ Login Failed (Whitespace matters!)")
  {:error, _} -> IO.puts("❌ Login Error")
end

IO.puts("Attempting login with UNTRIMMED: '#{email_spaced}'")
case Ash.Query.for_read(User, :sign_in_with_password, %{email: email_spaced, password: password})
     |> Accounts.read_one() do
  {:ok, _} -> IO.puts("✅ Login Success with original whitespace")
  nil -> IO.puts("❌ Login Failed even with original whitespace?")
end
