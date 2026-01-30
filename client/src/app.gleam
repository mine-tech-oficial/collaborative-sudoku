import app/ffi
import gleam/dynamic/decode
import gleam/int
import gleam/result
import gleam/yielder
import lustre
import lustre/effect
import lustre/element
import lustre/element/html
import lustre/event
import ygleam/y
import ygleam/y_doc
import ygleam/y_map

type Model {
  Model(doc: y.Doc)
}

type Msg {
  Inc
  Dec
  ReceivedUpdate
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
  #(Model(doc), on_doc_update(doc))
}

fn update(model: Model, msg: Msg) -> #(Model, effect.Effect(Msg)) {
  case msg {
    Inc -> {
      #(model, increment(model, 1))
    }
    Dec -> {
      #(model, increment(model, -1))
    }
    ReceivedUpdate -> #(model, effect.none())
  }
}

fn increment(model: Model, offset: Int) -> effect.Effect(Msg) {
  use _ <- effect.from()
  let count =
    y_doc.get_map(model.doc, "counter")
    |> y_map.get(y_doc.client_id(model.doc))
    |> decode.run(decode.int)
    |> result.unwrap(0)
  echo y_doc.get_map(model.doc, "counter")
    |> y_map.set(y_doc.client_id(model.doc), y.int(count + offset))
    |> y_map.to_json
  Nil
}

fn on_doc_update(doc: y.Doc) -> effect.Effect(Msg) {
  use dispatch <- effect.from()
  ffi.on_update(doc, fn(update, origin, doc, transaction) {
    dispatch(ReceivedUpdate)
    Nil
  })
  Nil
}

fn get_count(model: Model) -> Int {
  y_doc.get_map(model.doc, "counter")
  |> y_map.values
  |> yielder.map(fn(value) {
    value
    |> decode.run(decode.int)
    |> result.unwrap(0)
  })
  |> yielder.fold(0, int.add)
}

fn view(model: Model) -> element.Element(Msg) {
  html.div([], [
    html.button([event.on_click(Inc)], [html.text("+")]),
    html.text(int.to_string(get_count(model))),
    html.button([event.on_click(Dec)], [html.text("-")]),
  ])
}
