defmodule Ashflow.Accounts.Token do
  use Ash.Resource,
    domain: Ashflow.Accounts,
    data_layer: AshPostgres.DataLayer,
    extensions: [AshAuthentication.TokenResource]

  postgres do
    repo(Ashflow.Repo)
    table("tokens")
  end
end
