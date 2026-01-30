import ygleam/y

pub type WebsocketProvider

pub type ConnectionStatus {
  Disconnected
  Connecting
  Connected
}

@external(javascript, "./app_ffi.mjs", "new_websocket_provider")
pub fn new_websocket_provider(
  server_url: String,
  room: String,
  doc: y.Doc,
) -> WebsocketProvider

@external(javascript, "./app_ffi.mjs", "on_status")
pub fn on_status(
  websocket_provider: WebsocketProvider,
  handler: fn(ConnectionStatus) -> Nil,
) -> Nil

@external(javascript, "./app_ffi.mjs", "on_update")
pub fn on_update(
  doc: y.Doc,
  handler: fn(BitArray, origin, y.Doc, y.Transaction) -> Nil,
) -> Nil
