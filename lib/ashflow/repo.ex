defmodule Ashflow.Repo do
  use AshPostgres.Repo,
    otp_app: :ashflow

  # Optional: define min_pg_version
  def min_pg_version do
    %Version{major: 16, minor: 0, patch: 0}
  end

  # Optional: include ash-functions extension if needed
  def installed_extensions do
    ["ash-functions", "citext"]
  end
end
