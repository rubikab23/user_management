# verify_mfa.exs
alias Ashflow.Accounts.User

# 1. Register User
email = "mfa_user_#{System.unique_integer()}@example.com"
IO.puts "Registering user: #{email}"
user = 
  User
  |> Ash.Changeset.for_create(:register_with_password, %{
    email: email,
    password: "password123",
    password_confirmation: "password123",
    name: "MFA User",
    role: :user
  })
  |> Ash.create!(actor: nil)

IO.puts "User registered."

# 2. Generate Secret
secret = NimbleTOTP.secret()
secret_base32 = Base.encode32(secret, padding: false)
IO.puts "Generated Secret (Base32): #{secret_base32}"

# 3. Save Secret to User
# We need to simulate the user doing this for themselves
user_with_secret = 
  user
  |> Ash.Changeset.for_update(:set_totp_secret, %{totp_secret: secret_base32})
  |> then(fn changeset ->
    try do
      Ash.update!(changeset, actor: user)
    rescue
      e ->
        IO.inspect(e, label: "Update FAILED")
        exit({:shutdown, 1})
    end
  end)

IO.puts "Secret saved to user."

# 4. Generate a valid code
code = NimbleTOTP.verification_code(secret)
IO.puts "Generated Code: #{code}"

# 5. Verify (Simulation)
# In a real app, AshAuthentication strategy would do this check internally during login.
# Here we verify that the secret stored on the user actually works with NimbleTOTP.

stored_secret = Base.decode32!(user_with_secret.totp_secret, padding: false)
is_valid = NimbleTOTP.valid?(stored_secret, code)

if is_valid do
  IO.puts "SUCCESS: TOTP Code verified against stored user secret."
else
  IO.puts "FAILURE: TOTP Code did not match."
  exit({:shutdown, 1})
end
