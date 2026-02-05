defmodule AshflowWeb.TicketLive do
  use AshflowWeb, :live_view

  # on_mount {AshflowWeb.LiveUserAuth, :live_user_required} # Disabled for direct access
  alias Ashflow.Support.Ticket
  alias Ashflow.Accounts.User
  alias Ashflow.Support.Workers.TicketCleanupWorker

  def mount(params, _session, socket) do
    current_user = ensure_current_user(socket, params)

    tickets = Ash.read!(Ticket, actor: current_user)
    users = Ash.read!(User, actor: current_user)

    form = ticket_form(current_user)

    if connected?(socket) do
      AshflowWeb.Endpoint.subscribe("ticket:created")
      AshflowWeb.Endpoint.subscribe("ticket:updated")
      AshflowWeb.Endpoint.subscribe("ticket:deleted")
    end

    socket =
      socket
      |> assign(
        current_scope: Map.get(socket.assigns, :current_scope),
        current_user: current_user,
        users: users,
        form: form
      )
      |> stream(:tickets, seed_welcome_ticket(tickets, current_user))

    {:ok, socket}
  end

  def handle_params(params, _uri, socket) do
    # Reload current user based on params (if user_id changed)
    current_user = ensure_current_user(socket, params)
    
    # Reload tickets and users for the new context
    tickets = Ash.read!(Ticket, actor: current_user)
    users = Ash.read!(User, actor: current_user)

    {:noreply,
     socket
     |> assign(current_user: current_user, users: users, form: ticket_form(current_user))
     |> stream(:tickets, tickets, reset: true)}
  end

  def handle_event("validate", params, socket) do
    params = Map.get(params, "ticket") || Map.get(params, "form") || %{}
    handle_ticket_validate(params, socket)
  end

  def handle_event("save", params, socket) do
    params = Map.get(params, "ticket") || Map.get(params, "form") || %{}
    handle_ticket_save(params, socket)
  end

  def handle_event("delete", %{"id" => id}, socket) do
    Ticket
    |> Ash.get!(id, actor: socket.assigns.current_user)
    |> Ash.destroy!(actor: socket.assigns.current_user)

    {:noreply,
     stream(socket, :tickets, Ash.read!(Ticket, actor: socket.assigns.current_user), reset: true)}
  end

  def handle_event("close", %{"id" => id}, socket) do
    Ticket
    |> Ash.get!(id, actor: socket.assigns.current_user)
    |> Ash.update!(:close, actor: socket.assigns.current_user)

    {:noreply,
     stream(socket, :tickets, Ash.read!(Ticket, actor: socket.assigns.current_user), reset: true)}
  end

  def handle_event("switch_user", %{"user_id" => user_id}, socket) do
    {:noreply, push_patch(socket, to: ~p"/tickets?user_id=#{user_id}")}
  end

  def handle_event("enqueue_cleanup", _params, socket) do
    job = TicketCleanupWorker.new(%{"older_than_minutes" => 60})

    case Oban.insert(job) do
      {:ok, _job} ->
        {:noreply, put_flash(socket, :info, "Cleanup job enqueued.")}

      {:error, _reason} ->
        {:noreply, put_flash(socket, :error, "Failed to enqueue cleanup job.")}
    end
  end

  defp handle_ticket_validate(params, socket) do
    form = Form.validate(socket.assigns.form, params)
    {:noreply, assign(socket, form: form)}
  end

  defp handle_ticket_save(params, socket) do
    params = Map.put(params, "opener_id", socket.assigns.current_user.id)

    case Form.submit(socket.assigns.form, params: params) do
      {:ok, _ticket} ->
        {:noreply,
         socket
         |> stream(:tickets, Ash.read!(Ticket, actor: socket.assigns.current_user), reset: true)
         |> assign(form: ticket_form(socket.assigns.current_user))}

      {:error, form} ->
        {:noreply, assign(socket, form: form)}
    end
  end

  def handle_info(%{topic: "ticket:created", payload: %{data: ticket}}, socket) do
    if ticket_visible_to_actor?(ticket, socket.assigns.current_user) do
      {:noreply, stream_insert(socket, :tickets, ticket)}
    else
      {:noreply, socket}
    end
  end

  def handle_info(%{topic: "ticket:updated", payload: %{data: ticket}}, socket) do
    if ticket_visible_to_actor?(ticket, socket.assigns.current_user) do
      {:noreply, stream_insert(socket, :tickets, ticket)}
    else
      {:noreply, socket}
    end
  end

  def handle_info(%{topic: "ticket:deleted", payload: %{data: ticket}}, socket) do
    {:noreply, stream_delete(socket, :tickets, ticket)}
  end

  def render(assigns) do
    ~H"""
    <Layouts.app flash={@flash} current_scope={@current_scope}>
      <div class="mx-auto w-full max-w-4xl space-y-6">
        <div class="flex items-center justify-between">
          <div>
            <p class="text-xs font-semibold uppercase tracking-[0.35em] text-slate-400">Support</p>
            <h1 class="mt-2 text-3xl font-semibold text-slate-900">Tickets</h1>
          </div>
          <span class="rounded-full border border-slate-200 bg-white px-3 py-1 text-xs font-semibold text-slate-500">
            Live queue
          </span>
        </div>

        <!-- User Switcher for Demo -->
        <div class="rounded-xl border border-blue-100 bg-blue-50 p-4">
          <form phx-change="switch_user">
             <label class="text-sm font-semibold text-blue-900">Simulate View As:</label>
             <select name="user_id" class="mt-1 block w-full rounded-md border-blue-200 text-sm focus:border-blue-500 focus:ring-blue-500">
               <%= for user <- @users do %>
                 <option value={user.id} selected={user.id == @current_user.id}>
                   <%= user.name || user.email %> (<%= user.role %>)
                 </option>
               <% end %>
             </select>
          </form>
        </div>

        <div class="rounded-2xl border border-slate-200 bg-white p-6 shadow-sm">
          <h2 class="text-lg font-semibold text-slate-900">New ticket</h2>
          <p class="mt-1 text-sm text-slate-500">Assign a representative so it stays visible to you.</p>

          <.form for={@form} id="ticket-form" phx-change="validate" phx-submit="save" class="mt-5 grid gap-4">
            <.input field={@form[:subject]} label="Subject" placeholder="Login issue on mobile" />
            <div class="grid gap-4 md:grid-cols-2">
              <.input
                field={@form[:status]}
                label="Status"
                type="select"
                options={[:open, :closed]}
              />
              <.input
                field={@form[:priority]}
                label="Priority"
                type="select"
                options={[:low, :high, :urgent]}
              />
            </div>
            <.input
              field={@form[:representative_id]}
              label="Representative"
              type="select"
              options={Enum.map(@users, &{&1.email, &1.id})}
            />
            <div class="flex items-center justify-end">
              <div class="flex items-center gap-3">
                <button
                  type="button"
                  id="ticket-cleanup-button"
                  phx-click="enqueue_cleanup"
                  class="inline-flex items-center gap-2 rounded-full border border-slate-200 bg-white px-5 py-2 text-sm font-semibold text-slate-700 transition hover:-translate-y-0.5 hover:border-slate-300"
                >
                  Run cleanup
                </button>
                <button
                  type="submit"
                  class="inline-flex items-center gap-2 rounded-full bg-slate-900 px-5 py-2 text-sm font-semibold text-white transition hover:-translate-y-0.5 hover:bg-slate-800"
                >
                  Create ticket
                  <.icon name="hero-arrow-right" class="size-4" />
                </button>
              </div>
            </div>
          </.form>
        </div>

        <div
          id="tickets"
          phx-update="stream"
          class="divide-y divide-slate-200 rounded-2xl border border-slate-200 bg-white"
        >
          <div class="hidden px-4 py-6 text-center text-sm text-slate-500 only:block">
            No tickets yet. Create one above.
          </div>
          <div :for={{id, ticket} <- @streams.tickets} id={id} class="flex items-center justify-between px-4 py-4">
            <div>
              <h3 class="text-sm font-semibold text-slate-900">{ticket.subject}</h3>
              <div class="mt-1 flex items-center gap-2 text-xs text-slate-500">
                <span class={[
                  "rounded-full px-2 py-0.5 font-semibold",
                  if(ticket.status == :open, do: "bg-emerald-50 text-emerald-700", else: "bg-slate-100 text-slate-600")
                ]}>
                  {ticket.status}
                </span>
                <span class={[
                  "rounded-full px-2 py-0.5 font-semibold",
                  if(ticket.priority == :urgent, do: "bg-rose-50 text-rose-700", else: "bg-slate-100 text-slate-600")
                ]}>
                  {ticket.priority}
                </span>
              </div>
            </div>

            <%= if ticket.status == :open and (@current_user.role == :representative or @current_user.role == :admin) do %>
              <button phx-click="close" phx-value-id={ticket.id} class="ml-2 text-xs font-semibold text-emerald-600">
                Close
              </button>
            <% end %>
            <%= if ticket.opener_id == @current_user.id or @current_user.role == :admin do %>
              <button phx-click="delete" phx-value-id={ticket.id} class="ml-2 text-xs font-semibold text-rose-600">
                Delete
              </button>
            <% end %>
          </div>
        </div>
      </div>
    </Layouts.app>
    """
  end

  defp ticket_form(current_user) do
    Form.for_create(Ticket, :create,
      api: Ashflow.Support,
      actor: current_user,
      forms: [auto?: true]
    )
    |> to_form(as: :ticket)
  end

  defp seed_welcome_ticket([], current_user) do
    ticket =
      Ticket
      |> Ash.Changeset.for_create(:create, %{
        subject: "Welcome! This is a sample ticket.",
        priority: :low,
        status: :open,
        opener_id: current_user.id
      })
      |> Ash.create!(actor: current_user)

    [ticket]
  end

  defp seed_welcome_ticket(tickets, _current_user), do: tickets

  defp ticket_visible_to_actor?(ticket, current_user) do
    ticket.opener_id == current_user.id || ticket.representative_id == current_user.id
  end

  defp ensure_current_user(socket, params) do
    user_id = params["user_id"]

    if user_id do
      Ash.get!(User, user_id)
    else
      if socket.assigns[:current_user] do
        socket.assigns.current_user
      else
        case Ash.read_one(Ash.Query.limit(User, 1)) do
          {:ok, user} when not is_nil(user) ->
            user

          _ ->
            User
            |> Ash.Changeset.for_create(:register_with_password, %{
              email: "demo@ashflow.com",
              password: "password123",
              password_confirmation: "password123",
              name: "Demo User",
              role: :user
            })
            |> Ash.create!()
        end
      end
    end
  end
end
