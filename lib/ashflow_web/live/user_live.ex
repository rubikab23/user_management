defmodule AshflowWeb.UserLive do
  use AshflowWeb, :live_view

  alias Ashflow.Accounts.User
  alias AshAuthentication.Info

  @impl true
  def mount(params, _session, socket) do
    # Auto-login mechanism with param override
    current_user = ensure_current_user(socket, params)
    
    password_strategy = Info.strategy!(User, :password)
    users = Ash.read!(Ash.Query.load(User, [:open_tickets]), actor: current_user)

    socket =
      socket
      |> assign(
        current_scope: Map.get(socket.assigns, :current_scope),
        form: user_form(password_strategy, current_user),
        password_strategy: password_strategy,
        current_user: current_user
      )
      |> stream(:users, users, reset: true)

    {:ok, socket}
  end

  @impl true
  def handle_params(params, _uri, socket) do
    current_user = ensure_current_user(socket, params)
    {:noreply, assign(socket, current_user: current_user)}
  end

  @impl true
  def handle_event("switch_user", %{"user_id" => user_id}, socket) do
    {:noreply, push_patch(socket, to: ~p"/users?user_id=#{user_id}")}
  end

  @impl true
  def handle_event("validate", %{"form" => params}, socket) do
    form = Form.validate(socket.assigns.form, params)
    {:noreply, assign(socket, form: form)}
  end

  @impl true
  def handle_event("save", %{"form" => params}, socket) do
    case Form.submit(socket.assigns.form, params: params) do
      {:ok, user} ->
        {:noreply,
         socket
         |> stream_insert(:users, user)
         |> assign(form: user_form(socket.assigns.password_strategy, socket.assigns.current_user))}

      {:error, form} ->
        # Safely handle errors - they may not always be a list
        error_msg = 
          case form.errors do
            errors when is_list(errors) ->
              errors
              |> Enum.map(fn {field, msg} -> "#{field}: #{inspect(msg)}" end)
              |> Enum.join("; ")
            _ -> 
              "Form validation failed"
          end
        
        # Safely handle source errors (Ash errors)
        source_errors = 
          case form.source.errors do
            errors when is_list(errors) ->
              errors
              |> Enum.map(&Exception.message/1)
              |> Enum.join("; ")
            _ -> 
              "Unknown error"
          end

        final_msg = "Error: #{error_msg}. Source: #{source_errors}"

        {:noreply, 
         socket
         |> put_flash(:error, final_msg)
         |> assign(form: form)}
    end
  end

  @impl true
  def handle_event("delete", %{"id" => id}, socket) do
    User
    |> Ash.get!(id, actor: socket.assigns.current_user)
    |> Ash.destroy!(actor: socket.assigns.current_user)

    {:noreply, stream_delete(socket, :users, %User{id: id})}
  end

  @impl true
  def render(assigns) do
    ~H"""
    <Layouts.app flash={@flash} current_scope={@current_scope}>
      <div class="mx-auto mt-10 w-full max-w-3xl rounded-2xl border border-slate-200 bg-white p-6 shadow-sm">
        <div class="flex items-center justify-between">
          <div>
            <p class="text-sm font-semibold uppercase tracking-[0.2em] text-slate-400">Admin</p>
            <h1 class="mt-2 text-3xl font-semibold text-slate-900">User Management</h1>
          </div>
          <span class="rounded-full border border-slate-200 bg-slate-50 px-3 py-1 text-xs font-semibold text-slate-500">
            Secure access
          </span>
        </div>

        <!-- User Switcher for Demo -->
        <div class="mt-6 rounded-xl border border-blue-100 bg-blue-50 p-4">
          <form phx-change="switch_user">
             <label class="text-sm font-semibold text-blue-900">Simulate View As:</label>
             <select name="user_id" class="mt-1 block w-full rounded-md border-blue-200 text-sm focus:border-blue-500 focus:ring-blue-500">
               <%= for {id, user} <- @streams.users do %>
                 <option value={user.id} selected={user.id == @current_user.id}>
                   <%= user.name || user.email %> (<%= user.role %>)
                 </option>
               <% end %>
             </select>
          </form>
        </div>

        <div class="mt-8 rounded-2xl border border-slate-200 bg-slate-50 p-5">
          <h2 class="text-lg font-semibold text-slate-900">Add a user</h2>
          <p class="mt-1 text-sm text-slate-500">Set a password so they can sign in right away.</p>

          <.form for={@form} id="user-form" phx-change="validate" phx-submit="save" class="mt-5 grid gap-4">
            <div class="grid gap-4 md:grid-cols-2">
              <.input field={@form[:name]} type="text" label="Name" placeholder="Alex Rivers" />
              <.input
                field={@form[:email]}
                type="email"
                label="Email"
                placeholder="alex@example.com"
                autocomplete="email"
              />
              <.input
                field={@form[:role]}
                type="select"
                label="Role"
                options={[User: :user, Representative: :representative, Admin: :admin]}
              />
            </div>
            <div class="grid gap-4 md:grid-cols-2">
              <.input
                field={@form[:password]}
                type="password"
                label="Password"
                placeholder="Minimum 8 characters"
                autocomplete="new-password"
              />
              <.input
                field={@form[:password_confirmation]}
                type="password"
                label="Confirm password"
                placeholder="Repeat password"
                autocomplete="new-password"
              />
            </div>
            <div class="flex items-center justify-end">
              <button
                type="submit"
                class="inline-flex items-center gap-2 rounded-full bg-slate-900 px-5 py-2 text-sm font-semibold text-white transition hover:-translate-y-0.5 hover:bg-slate-800"
              >
                Create user
                <.icon name="hero-arrow-right" class="size-4" />
              </button>
            </div>
          </.form>
        </div>

        <div class="mt-8">
          <h2 class="text-lg font-semibold text-slate-900">Users list</h2>
          <div
            id="users"
            phx-update="stream"
            class="mt-4 divide-y divide-slate-200 rounded-2xl border border-slate-200"
          >
            <div class="hidden px-4 py-6 text-center text-sm text-slate-500 only:block">
              No users yet. Add one above.
            </div>
            <div :for={{id, user} <- @streams.users} id={id} class="flex items-center justify-between px-4 py-3">
              <div>
                <p class="text-sm font-semibold text-slate-900">{user.name || "No name"}</p>
                <p class="text-xs text-slate-500">{user.email}</p>
              </div>
              <div class="flex items-center gap-3">
                <span :if={user.open_tickets && user.open_tickets > 0} class="rounded-full bg-amber-50 px-3 py-1 text-xs font-semibold text-amber-700">
                  {user.open_tickets} Open Ticket{if user.open_tickets != 1, do: "s"}
                </span>
                <span class="rounded-full bg-emerald-50 px-3 py-1 text-xs font-semibold text-emerald-700">
                   Active
                </span>
                <span class="rounded-full bg-indigo-50 px-3 py-1 text-xs font-semibold text-indigo-700 capitalize">
                  {user.role || :user}
                </span>
                <%= if @current_user.role == :admin and user.id != @current_user.id do %>
                  <button phx-click="delete" phx-value-id={user.id} class="text-xs font-semibold text-rose-600 hover:text-rose-800">
                    Delete
                  </button>
                <% end %>
              </div>
            </div>
          </div>
        </div>
      </div>
    </Layouts.app>
    """
  end

  defp user_form(password_strategy, _current_user) do
    Form.for_create(User, password_strategy.register_action_name,
      api: Ashflow.Accounts,
      # actor: current_user, # Registration doesn't strictly need actor if public
      forms: [auto?: true]
    )
    |> to_form()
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
             # Fallback if no user exists
             nil
        end
      end
    end
  end
end
