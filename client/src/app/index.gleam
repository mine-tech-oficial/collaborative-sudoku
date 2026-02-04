import gleam/option.{None}
import lustre/attribute
import lustre/effect
import lustre/element
import lustre/element/html
import lustre/event
import modem

pub type Model {
  Model(room: String)
}

pub type Msg {
  UserUpdatedRoomCode(room: String)
  UserEnteredRoom
}

pub fn init() -> Model {
  Model("")
}

pub fn view(model: Model) -> element.Element(Msg) {
  html.div([], [
    html.input([
      attribute.value(model.room),
      event.on_input(UserUpdatedRoomCode),
      attribute.placeholder("Enter room code"),
    ]),
    html.button([event.on_click(UserEnteredRoom)], [html.text("Enter room")]),
  ])
}

pub fn update(model: Model, msg: Msg) -> #(Model, effect.Effect(Msg)) {
  case msg {
    UserUpdatedRoomCode(room:) -> #(Model(room:), effect.none())
    UserEnteredRoom -> #(model, modem.push("/game/" <> model.room, None, None))
  }
}
