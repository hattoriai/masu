defmodule Masu.Column do
  @moduledoc """
  A column of a grid: which value of a row it shows, how, and what a
  person may do with it.

  A grid makes its columns from its `:col` slots (see
  `Masu.Components.data_grid/1`):

      <:col field={:name} />
      <:col field={:total} type={:decimal} label="Total" width={140} />
      <:col :let={order} field={:status} type={:enum}>
        <.badge status={order.status} />
      </:col>

  ## Types

  The type says how the browser formats a value, in the grid's locale,
  how a filter reads the value it is given, and where the cell aligns:

    * `:text` (the default) and `:enum`, as they are;
    * `:integer`, `:number` and `:decimal`, as numbers, aligned to the end
      of the cell. A decimal goes to the browser as a string, so no digit
      is lost on the way;
    * `:date`, `:datetime` and `:time`;
    * `:boolean`, as a check mark.

  A column with an inner block is rendered by it, on the server, for each
  row that the browser shows; the type still says how it sorts and
  filters.

  `filters`, a list of `Masu.Filter` operators, limits a column's filters
  to those: the operators the app runs, in a controlled grid
  (`on_query`) whose app's queries have fewer than Masu (as a source's
  `c:Masu.Source.filters/2` does). Masu adds `:between` for a column that
  has `:gte` and `:lte`.

  `type={:auto}` is a column whose type the grid learns from its values,
  in the first block of rows of its source: integers make an `:integer`
  column, `Decimal`s a `:decimal` one, `Date`s a `:date` one, and so on;
  values of several types, or of none of these, make it `:text`. The
  grid keeps the type until its source changes. A column whose rows are
  a query tool's results, of no types, takes it.

  ## Rows as lists

  `field={2}` reads the value at that place of a row that is a list (from
  0): a query tool's rows, which come as lists of values in the order of
  its columns. Its key is the place as a string unless given.

  ## Fields of related rows

  `field={[:customer, :name]}` reads a field of a related row: a path of
  the row's associations (or keys of maps in it) to a field. Its key is
  the path joined with dots (`"customer.name"`) and its label the path in
  words ("Customer name") unless given. An Ecto source sorts, filters,
  searches and groups by it in the database, with a join; a list follows
  the path in each row. The column is read-only.

  A path through several related rows (a `has_many` or `many_to_many`:
  `[:tags, :name]`) is a column of many values: a list of the values of
  the rows that are loaded. It does not sort or group; it filters by
  "has any of" (`:in`), "has all of" (`:all_of`), "has none of"
  (`:none_of`), "has none" (`:is_nil`) and "has some" (`:not_nil`). The
  source says whether a path is of many values (an Ecto source from its
  associations, a list from its rows); `many={true}` says so for a
  source of your own.

  ## Editing

  In a grid that edits, `values` lists the values of an `:enum` column,
  which its editor offers (a schema's `Ecto.Enum` field has them unless
  given); `decimals` shows a `:decimal` or `:number` column with that
  many digits after the point, whatever the value has.

  ## Money, percentages and units

  `format` shows the values of a number column (`:integer`, `:number` or
  `:decimal`) as money, as a percentage or in a unit, with the browser's
  `Intl.NumberFormat` in the grid's locale:

      <:col field={:price} type={:decimal} format={[style: :currency, currency: "JPY"]} />
      <:col field={:share} type={:number} format={[style: :percent]} />
      <:col field={:progress} type={:integer} format={[style: :unit, unit: "percent"]} />
      <:col field={:weight} type={:number} format={[style: :unit, unit: "kilogram"]} />

    * `style` - `:decimal` (the default, a number as without `format`),
      `:currency`, `:percent` (of a fraction: `0.125` is 12.5%) or `:unit`;
    * `currency` - the ISO 4217 code of a `:currency` column (`"JPY"`,
      `"EUR"`), which it needs;
    * `currency_display` - `:symbol` (the default, `¥`, `€`),
      `:narrow_symbol` (`$` and not `US$`), `:code` (`JPY`) or `:name`
      (`Japanese yen`);
    * `unit` - the unit of a `:unit` column, which it needs: one of
      `Intl.NumberFormat`'s (`"percent"`, `"kilogram"`, `"celsius"`,
      `"kilometer-per-hour"`), as a string or an atom (`:kilometer_per_hour`).
      `"percent"` is a percentage of the value as it is: `50` shows `50%`,
      for values that are the percentage and not a fraction;
    * `unit_display` - `:short` (the default, `12 kg`), `:narrow` (`12kg`)
      or `:long` (`12 kilograms`).

  `decimals` still gives the digits after the point. Without it, money
  has the digits of its currency (none for JPY, two for EUR), a
  percentage those of its value (`0.125` shows `12.5%`), and a unit those
  of its value. A unit the browser does not know shows the number plain.

  Only what a cell shows changes: the column sorts, filters, edits,
  copies and exports its values as they are (`0.125`, `1200000`). A
  column of another type does not use `format` (a `type={:auto}` column
  whose values are not numbers).

  `editor` gives the column an editor of your own, in place of the one of
  its type; see `t:editor/0` and the [Editors of your own](editors.md)
  guide.

  ## Layout

  `width` is the column's width in pixels, of its type unless given, and
  at least `min_width` (48 unless given), the narrowest a person resizes
  it to.

  `grow` makes the column take the room the columns leave in a grid wider
  than them, from its width up: a title or a description, rather than
  empty room after the last column. `grow={2}` takes twice the share of a
  `grow` column. A grid narrower than its columns scrolls sideways, and a
  column that grows is its width there. A person who resizes the column
  gives it their width, and it grows no more (in a view, too); see
  `Masu.Layout`.

  `hidden` starts the column hidden (a person shows it from the columns
  menu), and `pinned={:start}` or `pinned={:end}` keeps it in view while
  the others scroll sideways. See `Masu.Layout`.

  ## Totals

  `aggregate={:sum}` totals the column in the row of each group and in a
  row of totals at the bottom of the grid; see `Masu.Group`.
  """

  @types [:text, :enum, :integer, :number, :decimal, :date, :datetime, :time, :boolean]

  @widths %{
    text: 200,
    enum: 140,
    integer: 120,
    number: 120,
    decimal: 140,
    date: 140,
    datetime: 200,
    time: 110,
    boolean: 100
  }

  @type type ::
          :text | :enum | :integer | :number | :decimal | :date | :datetime | :time | :boolean

  @type t :: %__MODULE__{
          key: String.t(),
          field: atom() | String.t() | non_neg_integer() | [atom()] | nil,
          value: (term() -> term()) | nil,
          label: String.t(),
          type: type(),
          width: pos_integer(),
          min_width: pos_integer(),
          grow: non_neg_integer(),
          align: :start | :center | :end,
          sortable: boolean(),
          filterable: boolean(),
          searchable: boolean(),
          editable: boolean() | nil,
          editable_if: (term() -> boolean()) | nil,
          creatable: boolean(),
          decimals: non_neg_integer() | nil,
          format: format() | nil,
          raw: boolean(),
          values: [term()] | nil,
          hidden: boolean(),
          pinned: :start | :end | nil,
          aggregate: aggregate() | nil,
          filter_ops: [Masu.Filter.op()] | nil,
          editor: editor() | nil,
          slot: map() | nil,
          auto: map() | nil,
          many: boolean() | nil
        }

  @typedoc """
  An editor of your own (`editor` on a `:col`):

    * a function component, of a form field: the grid renders it on the
      server, in a popover under the cell, and saves what its form posts
      (a component of Koyomi or Kotoba, a search of the server, any HEEx);
    * the name of an editor of the browser's, given to `configure` in the
      app's JavaScript (`{editors: {color: ...}}`), or `{name, options}`
      with options of it, which go to it as JSON.
  """
  @type editor ::
          {:form, (map() -> Phoenix.LiveView.Rendered.t())}
          | {:js, String.t(), map()}

  @typedoc """
  How a number column shows its values (`format` on a `:col`): as money,
  as a percentage or in a unit. See "Money, percentages and units" above.
  """
  @type format :: %{
          required(:style) => :decimal | :currency | :percent | :unit,
          optional(:currency) => String.t(),
          optional(:currency_display) => :symbol | :narrow_symbol | :code | :name,
          optional(:unit) => String.t(),
          optional(:unit_display) => :short | :narrow | :long
        }

  @styles [:decimal, :currency, :percent, :unit]
  @currency_displays [:symbol, :narrow_symbol, :code, :name]
  @unit_displays [:short, :narrow, :long]
  # Intl.NumberFormat's names of them.
  @js_displays %{symbol: "symbol", narrow_symbol: "narrowSymbol", code: "code", name: "name"}

  @aggregates [:sum, :avg, :min, :max, :count, :count_distinct]

  @typedoc """
  How a column totals its values, in a group's row and the totals row:
  `:sum`, `:avg`, `:min`, `:max`, `:count` (of the values that are not
  `nil`), `:count_distinct`, or, for a list, a function of the rows.
  """
  @type aggregate ::
          :sum | :avg | :min | :max | :count | :count_distinct | ([term()] -> term())

  defstruct [
    :key,
    :field,
    :value,
    :label,
    :slot,
    type: :text,
    width: 200,
    min_width: 48,
    grow: 0,
    align: :start,
    sortable: true,
    filterable: true,
    searchable: false,
    editable: nil,
    editable_if: nil,
    creatable: false,
    decimals: nil,
    format: nil,
    raw: false,
    values: nil,
    hidden: false,
    pinned: nil,
    aggregate: nil,
    # The operators its source filters it by (c:Masu.Source.filters/2);
    # nil: every operator of its type.
    filter_ops: nil,
    editor: nil,
    # A column of `type={:auto}`: its attributes, to make it again of the
    # type its values have (typed/2).
    auto: nil,
    # A path through several related rows: a list of values. nil: its
    # source says (c:Masu.Source.many?/2).
    many: nil
  ]

  @doc "The types a column can have."
  @spec types() :: [type()]
  def types, do: @types

  @doc """
  Makes a column from the attributes of a `:col` slot (or a keyword list
  or map of the same names).

  `field` names the value of a row (a key of a map or a field of a
  struct), or is a path to a field of a related row (`[:customer,
  :name]`); `value`, a function of the row, computes it instead. `key`
  names the column on the wire and in `Masu.Test`; it is the field as a
  string unless given. `label` is the field in words unless given.

  Raises `ArgumentError` for a column with neither `field` nor `value`,
  or with an unknown type.
  """
  @spec new(map() | keyword()) :: t()
  def new(attrs) when is_list(attrs), do: attrs |> Map.new() |> new()

  def new(attrs) when is_map(attrs) do
    {field, value, type} = check!(attrs)
    key = to_key(Map.get(attrs, :key) || field || raise_key(attrs))

    if type == :auto,
      do: %{new(Map.put(attrs, :type, :text)) | type: :auto, auto: attrs},
      else: build(attrs, key, field, value, type)
  end

  defp build(attrs, key, field, value, type) do
    min_width = or_default(attrs, :min_width, 48)

    %__MODULE__{
      key: key,
      field: field,
      value: value,
      label: or_default(attrs, :label, humanize(label_key(attrs, key, field))),
      type: type,
      width: max(or_default(attrs, :width, Map.fetch!(@widths, type)), min_width),
      min_width: min_width,
      grow: grow!(Map.get(attrs, :grow)),
      align: or_default(attrs, :align, default_align(type)),
      sortable: Map.get(attrs, :sortable, true) != false,
      filterable: Map.get(attrs, :filterable, true) != false,
      searchable: Map.get(attrs, :searchable, type in [:text, :enum]) == true,
      editable:
        if(is_function(Map.get(attrs, :editable), 1), do: nil, else: Map.get(attrs, :editable)),
      editable_if: if(is_function(Map.get(attrs, :editable), 1), do: Map.get(attrs, :editable)),
      decimals: decimals!(Map.get(attrs, :decimals)),
      format: format!(Map.get(attrs, :format)),
      raw: Map.get(attrs, :raw) == true,
      values: values!(Map.get(attrs, :values)),
      hidden: Map.get(attrs, :hidden) == true,
      pinned: pinned!(Map.get(attrs, :pinned)),
      aggregate: aggregate!(Map.get(attrs, :aggregate)),
      filter_ops: filters!(Map.get(attrs, :filters), type),
      editor: editor!(Map.get(attrs, :editor)),
      slot: if(Map.get(attrs, :inner_block), do: attrs),
      many: many!(Map.get(attrs, :many), field)
    }
  end

  defp grow!(grow) when grow in [nil, false, 0], do: 0
  defp grow!(true), do: 1
  defp grow!(grow) when is_integer(grow) and grow > 0, do: grow

  defp grow!(other),
    do:
      raise(
        ArgumentError,
        "a Masu column's grow is true, or a positive integer (its share of the room), got: #{inspect(other)}"
      )

  defp many!(nil, _field), do: nil
  defp many!(many, field) when is_boolean(many) and is_list(field), do: many
  defp many!(false, _field), do: false

  defp many!(other, field),
    do:
      raise(
        ArgumentError,
        "a Masu column's many is a boolean, of a column whose field is a path, got: " <>
          "#{inspect(other)} for the field #{inspect(field)}"
      )

  defp editor!(nil), do: nil
  defp editor!(fun) when is_function(fun, 1), do: {:form, fun}
  defp editor!(name) when is_binary(name) and name != "", do: {:js, name, %{}}
  defp editor!(name) when is_atom(name), do: editor!(Atom.to_string(name))

  defp editor!({name, options}) when is_map(options) or is_list(options),
    do: put_elem(editor!(name), 2, Map.new(options))

  defp editor!(other),
    do:
      raise(
        ArgumentError,
        "a Masu column's editor is a function component, the name of an editor of the browser's, " <>
          "or {name, options}, got: #{inspect(other)}"
      )

  @doc false
  # Whether the column edits with a form of the app's (a function component).
  @spec form_editor?(t()) :: boolean()
  def form_editor?(%__MODULE__{editor: {:form, _fun}}), do: true
  def form_editor?(%__MODULE__{}), do: false

  # The operators the app runs for the column (a controlled grid's): those
  # of its type, and between of at least and at most.
  defp filters!(nil, _type), do: nil

  defp filters!(ops, type) when is_list(ops) do
    case ops -- Masu.Filter.ops() do
      [] ->
        Masu.Filter.offered(ops, type)

      unknown ->
        raise ArgumentError,
              "a Masu column's filters are operators of Masu.Filter, got: #{inspect(unknown)}"
    end
  end

  defp filters!(other, _type),
    do:
      raise(
        ArgumentError,
        "a Masu column's filters is a list of operators, got: #{inspect(other)}"
      )

  defp decimals!(nil), do: nil
  defp decimals!(n) when is_integer(n) and n >= 0 and n <= 20, do: n

  defp decimals!(other),
    do: raise(ArgumentError, "a Masu column's decimals is 0 to 20, got: #{inspect(other)}")

  defp format!(nil), do: nil
  defp format!(format) when is_list(format), do: format |> Map.new() |> format!()

  defp format!(format) when is_map(format) do
    case Map.keys(format) -- [:style, :currency, :currency_display, :unit, :unit_display] do
      [] -> format |> Map.put_new(:style, :decimal) |> style!()
      unknown -> raise_format("unknown options #{inspect(unknown)}")
    end
  end

  defp format!(other), do: raise_format("it is a keyword list or a map, got: #{inspect(other)}")

  defp style!(%{style: :currency} = format) do
    currency = Map.get(format, :currency)
    display = Map.get(format, :currency_display) || :symbol

    unless is_binary(currency) and currency =~ ~r/^[A-Za-z]{3}$/,
      do:
        raise_format(
          "a :currency style needs a currency, an ISO 4217 code such as \"JPY\", got: #{inspect(currency)}"
        )

    unless display in @currency_displays,
      do:
        raise_format(
          "its currency_display is one of #{inspect(@currency_displays)}, got: #{inspect(display)}"
        )

    %{style: :currency, currency: String.upcase(currency), currency_display: display}
  end

  defp style!(%{style: style} = format) when style in @styles and style != :unit do
    if Map.get(format, :currency) || Map.get(format, :currency_display),
      do: raise_format("currency and currency_display are of a :currency style")

    if Map.get(format, :unit) || Map.get(format, :unit_display),
      do: raise_format("unit and unit_display are of a :unit style")

    %{style: style}
  end

  defp style!(%{style: :unit} = format) do
    unit = unit!(Map.get(format, :unit))
    display = Map.get(format, :unit_display) || :short

    if Map.get(format, :currency) || Map.get(format, :currency_display),
      do: raise_format("currency and currency_display are of a :currency style")

    unless display in @unit_displays,
      do:
        raise_format(
          "its unit_display is one of #{inspect(@unit_displays)}, got: #{inspect(display)}"
        )

    %{style: :unit, unit: unit, unit_display: display}
  end

  defp style!(%{style: style}),
    do: raise_format("its style is one of #{inspect(@styles)}, got: #{inspect(style)}")

  # Intl's units are words, and two of them with "-per-".
  defp unit!(unit) when is_atom(unit) and unit not in [nil, true, false],
    do: unit |> Atom.to_string() |> String.replace("_", "-") |> unit!()

  defp unit!(unit) when is_binary(unit) do
    if unit =~ ~r/^[a-z]+(-[a-z]+)*$/,
      do: unit,
      else:
        raise_format(
          "its unit is one of Intl.NumberFormat's, such as \"kilogram\", got: #{inspect(unit)}"
        )
  end

  defp unit!(unit),
    do:
      raise_format(
        ~s(a :unit style needs a unit, one of Intl.NumberFormat's such as "percent" or "kilogram", got: #{inspect(unit)})
      )

  defp raise_format(message),
    do: raise(ArgumentError, "a Masu column's format: " <> message)

  @doc false
  # The column's format for the browser: nil for a column that is not of
  # numbers, or shows them plain.
  @spec format_config(t()) :: map() | nil
  def format_config(%__MODULE__{type: type, format: %{style: style} = format})
      when type in [:integer, :number, :decimal] and style != :decimal do
    %{
      "style" => Atom.to_string(style),
      "currency" => format[:currency],
      "currencyDisplay" => Map.get(@js_displays, format[:currency_display])
    }
    |> then(fn config ->
      if style == :unit,
        do:
          Map.merge(config, %{
            "unit" => format.unit,
            "unitDisplay" => Atom.to_string(format.unit_display)
          }),
        else: config
    end)
  end

  def format_config(%__MODULE__{}), do: nil

  defp values!(nil), do: nil
  defp values!(values) when is_list(values), do: values

  defp values!(other),
    do: raise(ArgumentError, "a Masu column's values is a list, got: #{inspect(other)}")

  defp aggregate!(nil), do: nil
  defp aggregate!(aggregate) when aggregate in @aggregates, do: aggregate
  defp aggregate!(fun) when is_function(fun, 1), do: fun

  defp aggregate!(other) do
    raise ArgumentError,
          "a Masu column's aggregate is one of #{inspect(@aggregates)} or a function of the rows, got: #{inspect(other)}"
  end

  defp pinned!(pin) when pin in [nil, :start, :end], do: pin
  defp pinned!("start"), do: :start
  defp pinned!("end"), do: :end

  defp pinned!(pin),
    do: raise(ArgumentError, "a Masu column is pinned to :start or :end, got: #{inspect(pin)}")

  defp check!(attrs) do
    field = Map.get(attrs, :field)
    value = Map.get(attrs, :value)
    type = or_default(attrs, :type, :text)

    if is_nil(field) and is_nil(value) do
      raise ArgumentError, "a Masu column needs a field or a value, got: #{inspect(attrs)}"
    end

    unless type in @types or type == :auto do
      raise ArgumentError,
            "unknown Masu column type #{inspect(type)}; the types are #{inspect(@types)} or :auto"
    end

    {path!(field), value, type}
  end

  # A path of one step is its field.
  defp path!([field]) when is_atom(field) and field != nil, do: field

  defp path!([_, _ | _] = path) do
    if Enum.all?(path, &(is_atom(&1) and &1 != nil)), do: path, else: raise_field(path)
  end

  defp path!(field) do
    check_field!(field)
    field
  end

  defp check_field!(field) when is_atom(field) or is_binary(field), do: :ok
  defp check_field!(place) when is_integer(place) and place >= 0, do: :ok
  defp check_field!(field), do: raise_field(field)

  defp raise_field(field) do
    raise ArgumentError,
          "a Masu column's field is a key of a row, a path of keys to a field of a related row " <>
            "([:customer, :name]), or a place in a row that is a list (from 0), got: #{inspect(field)}"
  end

  # A slot's attribute that is not given is absent; one given as nil is
  # nil. Both take the default.
  defp or_default(attrs, key, default) do
    case Map.get(attrs, key) do
      nil -> default
      value -> value
    end
  end

  defp raise_key(attrs) do
    raise ArgumentError,
          "a Masu column with a value function needs a key, got: #{inspect(attrs)}"
  end

  @doc """
  Whether a person may edit the column's cells: its grid edits (it has a
  `changeset` or an `update`), the column names a field (not a `value`
  function), and it does not say `editable={false}`. A column whose
  `editable` is a function of the row edits the cells of the rows for
  which it gives `true` (see `editable?/2`).
  """
  @spec editable?(t()) :: boolean()
  def editable?(%__MODULE__{editable: editable}), do: editable == true

  @doc """
  Whether a person may edit the column's cell of a row: the column edits
  (`editable?/1`), and its `editable` function, if it has one, says so for
  the row.
  """
  @spec editable?(t(), term()) :: boolean()
  def editable?(%__MODULE__{editable: true, editable_if: nil}, _row), do: true
  def editable?(%__MODULE__{editable: true, editable_if: fun}, row), do: fun.(row) == true
  def editable?(%__MODULE__{}, _row), do: false

  @doc """
  A column of `type={:auto}` made again with a type (`infer/1`); any
  other column as it is.
  """
  @spec typed(t(), type()) :: t()
  def typed(%__MODULE__{type: :auto, auto: attrs}, type), do: new(Map.put(attrs, :type, type))
  def typed(%__MODULE__{} = column, _type), do: column

  @doc """
  The type of a column of these values: the type that every value which
  is not `nil` has (an integer and a float make `:number`), else `:text`.
  """
  @spec infer([term()]) :: type()
  def infer(values) do
    values
    |> Enum.reject(&is_nil/1)
    |> Enum.map(&type_of/1)
    |> Enum.uniq()
    |> case do
      [type] ->
        type

      types when types != [] ->
        if Enum.sort(types) == [:integer, :number], do: :number, else: :text

      [] ->
        :text
    end
  end

  defp type_of(value) when is_integer(value), do: :integer
  defp type_of(value) when is_float(value), do: :number
  defp type_of(value) when is_boolean(value), do: :boolean
  defp type_of(%Decimal{}), do: :decimal
  defp type_of(%Date{}), do: :date
  defp type_of(%DateTime{}), do: :datetime
  defp type_of(%NaiveDateTime{}), do: :datetime
  defp type_of(%Time{}), do: :time
  defp type_of(_value), do: :text

  @doc "The value of the column for a row."
  @spec get(t(), term()) :: term()
  def get(%__MODULE__{value: fun}, row) when is_function(fun, 1), do: fun.(row)

  def get(%__MODULE__{field: place}, row) when is_integer(place) and is_list(row),
    do: Enum.at(row, place)

  def get(%__MODULE__{field: [_ | _] = path}, row), do: follow(path, row)
  def get(%__MODULE__{field: field}, %{} = row), do: Map.get(row, field)
  def get(%__MODULE__{}, _row), do: nil

  @doc false
  # The value of the column for a row as the browser gets it: a list of
  # values, for a column of many values.
  @spec wire(t(), term()) :: term()
  def wire(%__MODULE__{many: true} = column, row),
    do: column |> get(row) |> List.wrap() |> Enum.map(&Masu.Value.to_wire/1)

  def wire(column, row), do: column |> get(row) |> Masu.Value.to_wire()

  @doc false
  # The value of the column for a row in one cell of a file (an export):
  # the values of a column of many values in one text, or nil.
  @spec flat(t(), term()) :: term()
  def flat(%__MODULE__{many: true} = column, row) do
    case wire(column, row) do
      [] -> nil
      values -> Enum.map_join(values, ", ", &to_string/1)
    end
  end

  def flat(column, row), do: get(column, row)

  # The value at the end of a path: nil where a related row is missing or
  # not loaded; the values of each of several rows (a list), without nils.
  defp follow([], value), do: value
  defp follow(_path, nil), do: nil
  defp follow(_path, %{__struct__: Ecto.Association.NotLoaded}), do: nil

  defp follow(path, rows) when is_list(rows),
    do: rows |> Enum.map(&follow(path, &1)) |> List.flatten() |> Enum.reject(&is_nil/1)

  defp follow([step | path], %{} = row), do: follow(path, Map.get(row, step))
  defp follow(_path, _value), do: nil

  @doc """
  Whether the column's values can be sorted and filtered by a database:
  it reads a field, or a path to a field of a related row, not a function
  of the row.
  """
  @spec stored?(t()) :: boolean()
  def stored?(%__MODULE__{value: nil, field: field}) when is_atom(field) and field != nil,
    do: true

  def stored?(%__MODULE__{value: nil, field: [_ | _]}), do: true
  def stored?(%__MODULE__{}), do: false

  @doc "Whether the column reads a field of a related row (`field={[:customer, :name]}`)."
  @spec path?(t()) :: boolean()
  def path?(%__MODULE__{value: nil, field: [_ | _]}), do: true
  def path?(%__MODULE__{}), do: false

  @doc "Whether the column's value is a list: a path through several related rows."
  @spec many?(t()) :: boolean()
  def many?(%__MODULE__{many: many}), do: many == true

  @doc "Finds a column by its key."
  @spec find([t()], String.t()) :: t() | nil
  def find(columns, key), do: Enum.find(columns, &(&1.key == key))

  defp to_key(key) when is_atom(key), do: Atom.to_string(key)
  defp to_key(key) when is_binary(key), do: key
  defp to_key(key) when is_integer(key), do: Integer.to_string(key)
  defp to_key([_ | _] = path), do: Enum.map_join(path, ".", &Atom.to_string/1)

  defp humanize(key) do
    key
    |> String.replace("_", " ")
    |> String.trim()
    |> String.capitalize()
  end

  # A path's label is its steps in words, unless it has a key of its own.
  defp label_key(attrs, key, field) do
    if is_list(field) and is_nil(Map.get(attrs, :key)),
      do: Enum.map_join(field, " ", &Atom.to_string/1),
      else: key
  end

  defp default_align(type) when type in [:integer, :number, :decimal], do: :end
  defp default_align(:boolean), do: :center
  defp default_align(_type), do: :start
end
