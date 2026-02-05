defmodule AshflowWeb.PageController do
  use AshflowWeb, :controller

  def home(conn, _params) do
    render(conn, :home)
  end
end
