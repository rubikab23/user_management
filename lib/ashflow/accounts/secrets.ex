defmodule Ashflow.Accounts.Secrets do
  use AshAuthentication.Secret

  def secret_for([:authentication, :tokens, :signing_secret], _resource, _opts) do
    # In prod, use system env
    {:ok, "super_secret_signing_key_for_development_purposes_only_1234567890"}
  end
end
