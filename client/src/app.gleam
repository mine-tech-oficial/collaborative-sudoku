import app/game
import app/index
import gleam/result
import gleam/uri
import lustre
import lustre/effect.{type Effect}
import lustre/element
import modem

type Model {
  Model(route: Route)
}

type Route {
  Index(model: index.Model)
  Game(room: String, model: game.Model)
}

type Msg {
  OnRouteChange(#(Route, Effect(Msg)))
  ReceivedIndexMsg(msg: index.Msg)
  ReceivedGameMsg(msg: game.Msg)
}

pub fn main() -> Nil {
  let app = lustre.application(init, update, view)
  let assert Ok(_) = lustre.start(app, "#app", [])
  Nil
}

fn init(_flags: a) -> #(Model, Effect(Msg)) {
  let #(route, effect) =
    modem.initial_uri()
    |> result.map(fn(uri) { uri.path_segments(uri.path) })
    |> fn(path) {
      case path {
        Ok([]) -> #(Index(index.init()), effect.none())
        Ok(["game", room]) -> {
          let #(model, effect) = game.init(room)
          #(Game(room, model), effect.map(effect, ReceivedGameMsg))
        }

        _ -> #(Index(index.init()), effect.none())
      }
    }
  #(Model(route), effect.batch([modem.init(on_url_change), effect]))
}

fn update(model: Model, msg: Msg) -> #(Model, Effect(Msg)) {
  case model.route, msg {
    _, OnRouteChange(#(route, effect)) -> #(Model(route: route), effect)
    Index(model), ReceivedIndexMsg(msg:) -> {
      let #(model, effect) = index.update(model, msg)
      #(Model(route: Index(model)), effect.map(effect, ReceivedIndexMsg))
    }
    Game(room, model), ReceivedGameMsg(msg:) -> {
      let #(model, effect) = game.update(model, msg)
      #(Model(route: Game(room, model)), effect.map(effect, ReceivedGameMsg))
    }
    _, _ -> #(model, effect.none())
  }
}

fn view(model: Model) -> element.Element(Msg) {
  case model.route {
    Index(model:) ->
      index.view(model)
      |> element.map(ReceivedIndexMsg)
    Game(room:, model:) ->
      game.view(model)
      |> element.map(ReceivedGameMsg)
  }
}

fn on_url_change(uri: uri.Uri) -> Msg {
  case uri.path_segments(uri.path) {
    [] -> OnRouteChange(#(Index(index.init()), effect.none()))
    ["game", room] -> {
      let #(game_model, effect) = game.init(room)
      OnRouteChange(#(
        Game(room, game_model),
        effect.map(effect, ReceivedGameMsg),
      ))
    }
    _ -> OnRouteChange(#(Index(index.init()), effect.none()))
  }
}
