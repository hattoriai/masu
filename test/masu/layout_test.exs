defmodule Masu.LayoutTest do
  # The layout of a grid whose app keeps it: the person's changes go to
  # the app (`on_layout`), and the app's changes come to the grid.
  use ExUnit.Case, async: true

  import Phoenix.ConnTest
  import Phoenix.LiveViewTest
  import Masu.Test

  @endpoint MasuTest.Endpoint

  defp shown(view), do: columns(view, "books")

  defp config_columns(view) do
    view
    |> render()
    |> LazyHTML.from_fragment()
    |> LazyHTML.query("#books")
    |> LazyHTML.attribute("data-masu")
    |> hd()
    |> JSON.decode!()
    |> Map.fetch!("columns")
  end

  defp heard(view), do: GenServer.call(view.pid, :heard)

  test "the person's moves, hides, pins and widths go to the app, as a Masu.Layout" do
    {:ok, view, _html} = live(build_conn(), "/layout")
    assert heard(view) == []

    layout(view, "books", widths: %{title: 300})
    layout(view, "books", order: ~w(author title year), hidden: [])
    layout(view, "books", pinned: %{author: :start})

    assert [first, second, third] = heard(view)
    assert %Masu.Layout{widths: %{"title" => 300}, hidden: ["year"]} = first
    assert %Masu.Layout{order: ~w(author title year), hidden: []} = second
    assert %Masu.Layout{pinned: %{"author" => :start}, widths: %{"title" => 300}} = third
    assert shown(view) == ~w(Author Title Year)
  end

  test "a column's hidden, pinned and width, changed by the app after the grid opens, show" do
    {:ok, view, _html} = live(build_conn(), "/layout")
    assert shown(view) == ~w(Title Author)

    send(
      view.pid,
      {:declare, hidden: ["author"], pinned: %{"year" => :start}, widths: %{"title" => 222}}
    )

    assert shown(view) == ~w(Year Title)

    assert [%{"key" => "year", "pinned" => "start"}, %{"key" => "title", "width" => 222}] =
             config_columns(view)

    # And back.
    send(view.pid, {:declare, hidden: [], pinned: %{}, widths: %{}})
    assert shown(view) == ~w(Title Author Year)
    assert heard(view) == []
  end

  test "a column the person hid, showed or pinned stays as they left it; the others follow the app" do
    {:ok, view, _html} = live(build_conn(), "/layout")

    # The person shows the year, and hides the author.
    layout(view, "books", hidden: ["author"])
    assert shown(view) == ~w(Title Year)

    # The app hides the title and the year: the title, untouched, hides;
    # the year stays as the person left it.
    send(view.pid, {:declare, hidden: ["title", "year"], pinned: %{}, widths: %{}})
    assert shown(view) == ~w(Year)

    # The app hides the author too: the person and the app agree, and
    # from then on the author follows the app's again.
    send(view.pid, {:declare, hidden: ["title", "year", "author"], pinned: %{}, widths: %{}})
    send(view.pid, {:declare, hidden: ["title"], pinned: %{}, widths: %{}})
    assert shown(view) == ~w(Author Year)
  end
end
