defmodule Ashflow.Accounts do
  use Ash.Domain,
    otp_app: :ashflow,
    extensions: [Ash.Policy, AshGraphql.Domain, AshJsonApi.Domain, AshAdmin.Domain]

  admin do
    show? true
  end

  resources do
    resource(Ashflow.Accounts.User)
    resource(Ashflow.Accounts.Account)
    resource(Ashflow.Accounts.Token)
  end
end
