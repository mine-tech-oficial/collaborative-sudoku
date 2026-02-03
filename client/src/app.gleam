import app/ffi
import app/grid.{type Grid, Grid}
import gleam/dynamic/decode
import gleam/int
import gleam/list
import gleam/option.{type Option, None, Some}
import gleam/result
import gleam/yielder
import iv.{type Array}
import lustre
import lustre/attribute
import lustre/effect
import lustre/element
import lustre/element/html
import lustre/event
import ygleam/y
import ygleam/y_doc
import ygleam/y_map

type Model {
  Model(doc: y.Doc, board: Grid, selected_cell: Option(#(Int, Int)))
}

type Msg {
  ReceivedUpdate(grid: Grid)
  SelectedCell(coord: #(Int, Int))
  UnselectedCell
  KeyPressed(key: String)
  DigitPressed(digit: Int)
  DeletePressed
}

pub fn main() -> Nil {
  let app = lustre.application(init, update, view)
  let assert Ok(_) = lustre.start(app, "#app", [])
  Nil
}

fn init(_flags: a) -> #(Model, effect.Effect(Msg)) {
  let doc = y_doc.new()
  y_doc.get_map(doc, "counter")
  |> y_map.set(y_doc.client_id(doc), y.int(0))
  ffi.new_websocket_provider("ws://localhost:8000/ws", "test", doc)
  |> ffi.on_status(fn(status) {
    echo status
    Nil
  })
  #(Model(doc, Grid(iv.repeat(None, 81)), None), on_doc_update(doc))
}

fn update(model: Model, msg: Msg) -> #(Model, effect.Effect(Msg)) {
  case msg {
    ReceivedUpdate(board) -> #(Model(..model, board:), effect.none())
    SelectedCell(coord) -> #(
      Model(..model, selected_cell: Some(coord)),
      effect.none(),
    )
    UnselectedCell -> #(Model(..model, selected_cell: None), effect.none())
    KeyPressed(key) ->
      case int.parse(echo key), model.selected_cell {
        Ok(digit), Some(coord) -> #(
          Model(
            ..model,
            board: Grid(result.unwrap(
              iv.set(model.board.array, 9 * coord.1 + coord.0, Some(digit)),
              model.board.array,
            )),
          ),
          update_doc(model.doc, coord, Some(digit)),
        )
        Error(Nil), Some(coord) if key == "Backspace" -> #(
          Model(
            ..model,
            board: Grid(result.unwrap(
              iv.set(model.board.array, 9 * coord.1 + coord.0, None),
              model.board.array,
            )),
          ),
          update_doc(model.doc, coord, None),
        )
        _, _ -> #(model, effect.none())
      }
    DigitPressed(digit) ->
      case model.selected_cell {
        Some(coord) -> #(
          Model(
            ..model,
            board: Grid(result.unwrap(
              iv.set(model.board.array, 9 * coord.1 + coord.0, Some(digit)),
              model.board.array,
            )),
          ),
          update_doc(model.doc, coord, Some(digit)),
        )
        _ -> #(model, effect.none())
      }
    DeletePressed ->
      case model.selected_cell {
        Some(coord) -> #(
          Model(
            ..model,
            board: Grid(result.unwrap(
              iv.set(model.board.array, 9 * coord.1 + coord.0, None),
              model.board.array,
            )),
          ),
          update_doc(model.doc, coord, None),
        )
        _ -> #(model, effect.none())
      }
  }
}

fn on_doc_update(doc: y.Doc) -> effect.Effect(Msg) {
  use dispatch <- effect.from()
  ffi.on_update(doc, fn(update, origin, doc, transaction) {
    dispatch(
      ReceivedUpdate(
        Grid(
          iv.index_map(iv.repeat(None, 81), fn(_, idx) {
            y_doc.get_map(doc, "grid")
            |> y_map.get(int.to_string(idx))
            |> decode.run(decode.int)
            |> result.map(Some)
            |> result.unwrap(None)
          }),
        ),
      ),
    )
    Nil
  })
  Nil
}

fn update_doc(
  doc: y.Doc,
  coord: #(Int, Int),
  value: Option(Int),
) -> effect.Effect(Msg) {
  use _ <- effect.from()
  y_doc.get_map(doc, "grid")
  |> y_map.set(int.to_string(9 * coord.1 + coord.0), y.nullable(value, y.int))

  Nil
}

fn view(model: Model) -> element.Element(Msg) {
  html.div([attribute.class("main")], [
    html.div(
      [attribute.class("sudoku-grid"), event.on_keydown(KeyPressed)],
      model.board
        |> grid.boxes
        |> iv.index_map(fn(box, box_idx) {
          html.div(
            [attribute.class("box")],
            iv.to_list(
              iv.index_map(box, fn(tile, cell_idx) {
                let x = 3 * { box_idx % 3 } + cell_idx % 3
                let y = 3 * { box_idx / 3 } + cell_idx / 3
                let is_selected = case model.selected_cell {
                  Some(#(x2, y2)) -> x == x2 && y == y2
                  None -> False
                }
                let on_click = case is_selected {
                  True -> UnselectedCell
                  False -> SelectedCell(#(x, y))
                }
                html.button(
                  [
                    attribute.classes([#("selected", is_selected)]),
                    event.on_click(on_click),
                  ],
                  [
                    html.text(case tile {
                      Some(num) -> int.to_string(num)
                      None -> ""
                    }),
                  ],
                )
              }),
            ),
          )
        })
        |> iv.to_list,
    ),
    html.div(
      [attribute.class("buttons")],
      list.append(
        list.range(1, 9)
          |> list.map(fn(digit) {
            html.button([event.on_click(DigitPressed(digit))], [
              html.text(int.to_string(digit)),
            ])
          }),
        [html.button([event.on_click(DeletePressed)], [html.text("Delete")])],
      ),
    ),
  ])
}
