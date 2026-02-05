defmodule Ashflow.Accounts.Account do
  use Ash.Resource,
    domain: Ashflow.Accounts,
    data_layer: AshPostgres.DataLayer

  postgres do
    repo(Ashflow.Repo)
    table("accounts")
  end

  attributes do
    uuid_primary_key(:id)
    attribute(:name, :string, allow_nil?: false)
  end

  relationships do
    has_many :users, Ashflow.Accounts.User
  end

  actions do
    defaults([:create, :read])
  end
end
