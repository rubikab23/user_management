defmodule Ashflow.Accounts.User do
  use Ash.Resource,
    domain: Ashflow.Accounts,
    data_layer: AshPostgres.DataLayer,
    extensions: [AshAuthentication, AshGraphql.Resource, AshJsonApi.Resource, AshAdmin.Resource],
    authorizers: [Ash.Policy.Authorizer]

  admin do
    actor? true
    table_columns [:id, :email, :name, :role]
  end

  json_api do
    type "user"
    routes do
      base "/users"
      get :read
      index :read
    end
  end

  identities do
    identity(:unique_email, [:email])
  end

  postgres do
    repo(Ashflow.Repo)
    table("users")
  end

  policies do
    bypass AshAuthentication.Checks.AshAuthenticationInteraction do
      authorize_if always()
    end

    policy action_type(:read) do
      authorize_if always()
    end

    policy action_type(:create) do
      authorize_if always()
    end

    policy action_type([:update, :destroy]) do
      authorize_if expr(id == ^actor(:id))
      authorize_if expr(^actor(:role) == :admin)
    end
  end


  attributes do
    uuid_primary_key(:id)
    attribute(:email, :ci_string, allow_nil?: false, public?: true)
    attribute(:hashed_password, :string, allow_nil?: false, sensitive?: true)
    attribute(:name, :string)
    attribute :role, :atom do
      constraints [one_of: [:user, :representative, :admin]]
      default :user
      allow_nil? false
      public? true
    end
    attribute :totp_secret, :string do
      allow_nil? true
      sensitive? true
      public? false
    end
  end

  graphql do
    type :user

    queries do
      get :user, :read
      list :users, :read
    end
  end

  relationships do
    belongs_to :account, Ashflow.Accounts.Account, allow_nil?: true
    has_many :tickets, Ashflow.Support.Ticket do
      destination_attribute :opener_id
    end
  end

  aggregates do
    count :open_tickets, :tickets do
      filter expr(status == :open)
    end
  end

  authentication do
    strategies do
      password :password do
        identity_field(:email)
        register_action_accept([:name, :role])
      end
    end

    tokens do
      enabled?(true)
      token_resource(Ashflow.Accounts.Token)
      signing_secret(Ashflow.Accounts.Secrets)
      require_token_presence_for_authentication?(true)
    end
  end

  actions do
    defaults([:create, :read, :update, :destroy])

    update :set_totp_secret do
      require_atomic? false
      accept [:totp_secret]
    end
  end

  changes do
    change(fn changeset, _ ->
      case Ash.Changeset.fetch_change(changeset, :email) do
        {:ok, email} when is_binary(email) ->
          Ash.Changeset.force_change_attribute(changeset, :email, String.trim(email))

        _ ->
          changeset
      end
    end)
  end

  preparations do
    prepare(fn query, _ ->
      case Ash.Query.fetch_argument(query, :email) do
        {:ok, email} when is_binary(email) ->
          Ash.Query.set_argument(query, :email, String.trim(email))

        _ ->
          query
      end
    end)
  end
end
