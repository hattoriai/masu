defmodule MasuTest.LayoutLive do
  @moduledoc """
  A grid whose layout is the app's: its columns' `hidden`, `pinned` and
  `width` come from the LiveView, which may change them after the grid
  opens, and `on_layout` hands it the person's changes.
  """
  use Phoenix.LiveView

  import Masu.Components

  @impl true
  def mount(_params, _session, socket) do
    {:ok,
     assign(socket,
       rows: [%{id: 1, title: "A title", author: "Ada", year: 1843}],
       hidden: ["year"],
       pinned: %{},
       widths: %{},
       heard: []
     )}
  end

  @impl true
  def handle_info({:declare, declared}, socket), do: {:noreply, assign(socket, declared)}

  def handle_info({:layout, layout}, socket),
    do: {:noreply, assign(socket, heard: socket.assigns.heard ++ [layout])}

  @impl true
  def handle_call(:heard, _from, socket), do: {:reply, socket.assigns.heard, socket}

  @impl true
  def render(assigns) do
    pid = self()
    assigns = assign(assigns, on_layout: &send(pid, {:layout, &1}))

    ~H"""
    <.data_grid id="books" rows={@rows} on_layout={@on_layout}>
      <:col
        :for={key <- ~w(title author year)a}
        field={key}
        hidden={to_string(key) in @hidden}
        pinned={@pinned[to_string(key)]}
        width={@widths[to_string(key)]}
      />
    </.data_grid>
    """
  end
end
