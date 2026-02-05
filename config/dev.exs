import Config

# Configure your database
config :ashflow, Ashflow.Repo,
  username: "postgres",
  # change if needed
  password: "rubika",
  hostname: "localhost",
  database: "ashflow_dev",
  stacktrace: true,
  show_sensitive_data_on_connection_error: true,
  pool_size: 10

# Phoenix endpoint configuration
config :ashflow, AshflowWeb.Endpoint,
  # Bind to all interfaces so Linux + Bandit can access localhost
  http: [ip: {0, 0, 0, 0}, port: 4000],
  check_origin: false,
  code_reloader: true,
  debug_errors: true,
  secret_key_base: "BKxwlKWeHGrWwWbT2mRy7HHmLl1H1n0o0rAjJAo0+/Celvk4UwlKVWpWc9kky7Ql",
  watchers: [
    esbuild: {Esbuild, :install_and_run, [:ashflow, ~w(--sourcemap=inline --watch)]},
    tailwind: {Tailwind, :install_and_run, [:ashflow, ~w(--watch)]}
  ]

# Live reload configuration
config :ashflow, AshflowWeb.Endpoint,
  live_reload: [
    web_console_logger: true,
    patterns: [
      ~r"priv/static/(?!uploads/).*\.(js|css|png|jpeg|jpg|gif|svg)$",
      ~r"priv/gettext/.*\.po$",
      ~r"lib/ashflow_web/router\.ex$",
      ~r"lib/ashflow_web/(controllers|live|components)/.*\.(ex|heex)$"
    ]
  ]

# Enable dev routes for dashboard and mailbox
config :ashflow, dev_routes: true

# Logger config
config :logger, :default_formatter, format: "[$level] $message\n"
config :phoenix, :stacktrace_depth, 20
config :phoenix, :plug_init_mode, :runtime

# Phoenix LiveView debug config
config :phoenix_live_view,
  debug_heex_annotations: true,
  debug_attributes: true,
  enable_expensive_runtime_checks: true

# Disable Swoosh API client (not needed in dev)
config :swoosh, :api_client, false
