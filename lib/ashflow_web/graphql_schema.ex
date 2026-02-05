defmodule AshflowWeb.GraphqlSchema do
  use Absinthe.Schema
  use AshGraphql, domains: [Ashflow.Accounts, Ashflow.Support]

  query do
    field :health_check, :boolean do
      description "Health check to ensure API is up."
      resolve fn _, _, _ -> {:ok, true} end
    end
  end
end
