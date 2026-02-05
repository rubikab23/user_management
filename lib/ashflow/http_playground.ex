defmodule Ashflow.HttpPlayground do
  @moduledoc """
  A playground module to demonstrate different HTTP clients and external APIs.
  """

  # --- Tesla Setup ---
  defmodule TeslaClient do
    use Tesla

    plug Tesla.Middleware.BaseUrl, "https://jsonplaceholder.typicode.com"
    plug Tesla.Middleware.JSON
    plug Tesla.Middleware.Logger
  end

  # --- Demo Functions ---

  def demo do
    IO.puts "\n--- Starting HTTP Client Demo ---\n"

    demo_tesla()
    demo_httpoison()
    demo_finch()
    demo_twilio()
    demo_certifi()

    IO.puts "\n--- Demo Completed ---\n"
  end

  def demo_tesla do
    IO.puts "1. [Tesla] Fetching a TODO item..."
    case TeslaClient.get("/todos/1") do
      {:ok, %{status: 200, body: body}} ->
        IO.puts "   SUCCESS: Got todo: #{inspect(body["title"])}"
      {:error, reason} ->
        IO.puts "   FAILURE: #{inspect(reason)}"
    end
  end

  def demo_httpoison do
    IO.puts "2. [HTTPoison] Fetching public IP (httpbin.org)..."
    case HTTPoison.get("https://httpbin.org/ip") do
      {:ok, %HTTPoison.Response{status_code: 200, body: body}} ->
        IO.puts "   SUCCESS: Body: #{body}"
      {:error, %HTTPoison.Error{reason: reason}} ->
        IO.puts "   FAILURE: #{inspect(reason)}"
    end
  end

  def demo_finch do
    IO.puts "3. [Finch] Making a raw request..."
    # Requesting google.com
    request = Finch.build(:get, "https://www.google.com")

    case Finch.request(request, Ashflow.Finch) do
      {:ok, %Finch.Response{status: 200}} ->
        IO.puts "   SUCCESS: Connected to Google!"
      {:error, reason} ->
        IO.puts "   FAILURE: #{inspect(reason)}"
    end
  end

  def demo_twilio do
    IO.puts "4. [ExTwilio] Mocking an SMS (Unit Test Style)..."
    # Since we don't have real creds, this will likely fail or just mock if configured right.
    # ExTwilio usually requires valid creds to make network calls, but we can inspect the module.
    IO.puts "   ExTwilio is configured with Account SID: #{Application.get_env(:ex_twilio, :account_sid)}"
  end

  def demo_certifi do
    IO.puts "5. [Certifi] Verifying SSL bundle path..."
    path = :certifi.cacertfile()
    IO.puts "   Certifi CA Bundle Path: #{path}"
  end
end
