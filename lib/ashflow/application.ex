defmodule Ashflow.Application do
  # See https://hexdocs.pm/elixir/Application.html
  # for more information on OTP Applications
  @moduledoc false

  use Application

  @impl true
  def start(_type, _args) do
    children = [
      AshflowWeb.Telemetry,
      Ashflow.Repo,
      {DNSCluster, query: Application.get_env(:ashflow, :dns_cluster_query) || :ignore},
      {Phoenix.PubSub, name: Ashflow.PubSub},
      {AshAuthentication.Supervisor, otp_app: :ashflow},
      {Oban, Application.fetch_env!(:ashflow, Oban)},
      {Finch, name: Ashflow.Finch},
      # Start a worker by calling: Ashflow.Worker.start_link(arg)
      # {Ashflow.Worker, arg},
      # Start to serve requests, typically the last entry
      AshflowWeb.Endpoint
    ]

    # See https://hexdocs.pm/elixir/Supervisor.html
    # for other strategies and supported options
    opts = [strategy: :one_for_one, name: Ashflow.Supervisor]
    Supervisor.start_link(children, opts)
  end

  # Tell Phoenix to update the endpoint configuration
  # whenever the application is updated.
  @impl true
  def config_change(changed, _new, removed) do
    AshflowWeb.Endpoint.config_change(changed, removed)
    :ok
  end
end
