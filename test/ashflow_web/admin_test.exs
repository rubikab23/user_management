defmodule AshflowWeb.AdminTest do
  use AshflowWeb.ConnCase

  test "GET /admin returns the admin dashboard", %{conn: conn} do
    conn = get(conn, "/admin")
    assert html_response(conn, 200) =~ "admin"
  end
end
