defmodule AshflowWeb.DebugLoginTest do
  use AshflowWeb.ConnCase

  import Ash.Seed

  setup do
    # Create the user directly
    user =
      Ashflow.Accounts.User
      |> Ash.Changeset.for_create(:register_with_password, %{
        email: "test_login@example.com",
        password: "Password123!",
        password_confirmation: "Password123!"
      })
      |> Ashflow.Accounts.create!()

    %{user: user}
  end

  test "can sign in with valid credentials", %{conn: conn} do
    # Simulating the form submission
    # AshAuthentication typically expects params nested under the subject name or strategy?
    # Inspecting the source of AshAuthentication.Phoenix, standard strategies usually just use the field names
    # but embedded in a map.
    # We will try the structure: %{"user" => %{"email" => ..., "password" => ...}}

    params = %{
      "user" => %{
        "email" => "test_login@example.com",
        "password" => "Password123!"
      }
    }

    conn =
      conn
      |> post(~p"/auth/user/password/sign_in", params)

    # We expect a redirect to "/" on success
    # If it fails, it redirects to "/sign-in"
    assert redirected_to(conn) == ~p"/"
  end
end
