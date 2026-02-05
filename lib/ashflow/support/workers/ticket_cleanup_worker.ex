defmodule Ashflow.Support.Workers.TicketCleanupWorker do
  use Oban.Worker, queue: :default, max_attempts: 3

  import Ash.Query

  alias Ashflow.Support.Ticket

  @impl true
  def perform(%Oban.Job{args: args}) do
    cutoff_minutes = Map.get(args, "older_than_minutes", 60)
    cutoff = DateTime.add(DateTime.utc_now(), -cutoff_minutes * 60, :second)

    query =
      Ticket
      |> filter(status == :closed and inserted_at < ^cutoff)

    tickets = Ash.read!(query, authorize?: false)

    Enum.each(tickets, fn ticket ->
      Ash.destroy!(ticket, authorize?: false)
    end)

    {:ok, %{deleted: length(tickets)}}
  end
end
