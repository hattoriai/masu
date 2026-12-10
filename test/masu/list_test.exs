defmodule Masu.ListTest do
  # A grid as a list (`select={:row}`, `select={:none}`), and columns
  # that neither resize nor move (`resizable={false}`, `movable={false}`).
  use ExUnit.Case, async: true

  import Phoenix.ConnTest
  import Phoenix.LiveViewTest
  import Masu.Test

  @endpoint MasuTest.Endpoint

  defp config(view) do
    view
    |> render()
    |> LazyHTML.from_fragment()
    |> LazyHTML.query("#people")
    |> LazyHTML.attribute("data-masu")
    |> hd()
    |> JSON.decode!()
  end

  defp classes(view) do
    view
    |> render()
    |> LazyHTML.from_fragment()
    |> LazyHTML.query("#people")
    |> LazyHTML.attribute("class")
    |> hd()
  end

  test "a grid that selects cells edits, adds rows and selects ranges, as before" do
    {:ok, view, _html} = live(build_conn(), "/list")
    config = config(view)

    assert %{"select" => "cell", "rangeSelect" => true, "creates" => true} = config
    assert Enum.all?(config["columns"], & &1["editable"])
    refute classes(view) =~ "masu-select-rows"
    [id | _] = ids(view, "people")
    assert :ok = edit(view, "people", [{id, :name, "Ada"}])
  end

  for select <- ~w(row none) do
    test "a grid with select={:#{select}} edits no cell, adds no row and selects no range" do
      {:ok, view, _html} = live(build_conn(), "/list?select=#{unquote(select)}")
      config = config(view)

      assert %{"select" => unquote(select), "rangeSelect" => false, "creates" => false} = config
      refute Enum.any?(config["columns"], & &1["editable"])
      assert classes(view) =~ "masu-select-rows"

      [id | _] = ids(view, "people")
      assert {:error, [{_id, "name", _message}]} = edit(view, "people", [{id, :name, "Ada"}])

      assert_raise ExUnit.AssertionError, ~r/does not add rows/, fn ->
        add_rows(view, "people", [%{name: "Ada", age: 36}])
      end
    end
  end

  test "columns that neither resize nor move: the person's widths and order are not taken" do
    {:ok, view, _html} = live(build_conn(), "/list?fixed=on")
    assert %{"resizable" => false, "movable" => false} = config(view)

    layout(view, "people", widths: %{name: 300}, order: ~w(age name), hidden: ["age"])

    assert columns(view, "people") == ["Name"]
    assert [%{"key" => "name", "width" => width}] = config(view)["columns"]
    assert width != 300
  end

  test "columns resize and move unless the grid says otherwise" do
    {:ok, view, _html} = live(build_conn(), "/list")
    assert %{"resizable" => true, "movable" => true} = config(view)

    layout(view, "people", widths: %{name: 300}, order: ~w(age name))
    assert columns(view, "people") == ["Age", "Name"]
  end
end
