defmodule Ashflow.Support do
  use Ash.Domain,
    otp_app: :ashflow,
    extensions: [AshGraphql.Domain, AshJsonApi.Domain, AshAdmin.Domain]

  admin do
    show? true
  end

  resources do
    resource Ashflow.Support.Ticket
  end
end
