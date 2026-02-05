defmodule Ashflow.Support.Ticket do
  use Ash.Resource,
    domain: Ashflow.Support,
    data_layer: AshPostgres.DataLayer,
    authorizers: [Ash.Policy.Authorizer],
    notifiers: [Ash.Notifier.PubSub],
    extensions: [AshOban, AshGraphql.Resource, AshJsonApi.Resource, AshAdmin.Resource]
  
  admin do
    table_columns [:id, :subject, :status, :priority, :opener_id]
  end

  json_api do
    type "ticket"
    routes do
      base "/tickets"
      get :read
      index :read
    end
  end

  postgres do
    repo Ashflow.Repo
    table "tickets"
  end

  oban do
    triggers do
      trigger :periodic_cleanup do
        action :cleanup_old_tickets
        scheduler_cron "* * * * *"
      end
    end
  end

  actions do
    defaults [:read, :destroy, create: [:subject, :priority, :status, :opener_id, :representative_id, :confidential_notes], update: [:status, :representative_id, :confidential_notes]]

    update :close do
      accept []
      change set_attribute(:status, :closed)
    end

    action :cleanup_old_tickets do
      run fn input, _context ->
         # Just a placeholder for the periodic job
         IO.puts("Cleaning up old tickets...")
         {:ok, :success}
      end
    end
  end

  attributes do
    uuid_primary_key :id

    attribute :subject, :string do
      allow_nil? false
    end

    attribute :status, :atom do
      constraints [one_of: [:open, :closed]]
      default :open
      allow_nil? false
    end

    attribute :priority, :atom do
      constraints [one_of: [:low, :high, :urgent]]
      default :low
      allow_nil? false
    end

    attribute :confidential_notes, :string do
      public? true
      allow_nil? true
    end

    timestamps()
  end

  relationships do
    belongs_to :opener, Ashflow.Accounts.User do
      allow_nil? false
    end

    belongs_to :representative, Ashflow.Accounts.User
  end

  calculations do
    calculate :is_urgent, :boolean, expr(priority == :urgent)
  end

  graphql do
    type :ticket

    queries do
      get :ticket, :read
      list :tickets, :read
    end
  end

  policies do
    policy action_type(:read) do
      authorize_if expr(opener_id == ^actor(:id))
      authorize_if expr(representative_id == ^actor(:id))
      authorize_if expr(^actor(:role) == :representative)
      authorize_if expr(^actor(:role) == :admin)
    end

    policy action(:create) do
      authorize_if always()
    end

    policy action(:update) do
      authorize_if expr(representative_id == ^actor(:id))
      authorize_if expr(^actor(:role) == :admin)
    end
    
    policy action(:close) do
      authorize_if expr(^actor(:role) == :representative)
      authorize_if expr(^actor(:role) == :admin)
    end

    policy action(:destroy) do
      authorize_if expr(opener_id == ^actor(:id))
      authorize_if expr(^actor(:role) == :admin)
    end
    
    policy action(:cleanup_old_tickets) do
      authorize_if always()
    end
  end

  field_policies do
    field_policy :confidential_notes do
      authorize_if expr(representative_id == ^actor(:id))
    end

    field_policy :* do
      authorize_if always()
    end
  end

  # Simplified PubSub setup for demonstration
  pub_sub do
    module AshflowWeb.Endpoint
    prefix "ticket"
    broadcast_type :phoenix_broadcast
    publish :create, ["created"]
    publish :update, ["updated", :id]
    publish :destroy, ["deleted", :id]
  end
end
