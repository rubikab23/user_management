defmodule AshflowWeb.JsonApiRouter do
  use AshJsonApi.Router,
    domains: [Ashflow.Accounts, Ashflow.Support],
    open_api_html_endpoints: [:redoc, :swagger_ui]
end
