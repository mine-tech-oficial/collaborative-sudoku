import * as Y from "yjs";
import { WebsocketProvider } from "y-websocket";
import {
  ConnectionStatus$Disconnected,
  ConnectionStatus$Connecting,
  ConnectionStatus$Connected,
} from "./ffi.mjs";
import { BitArray$BitArray } from "../gleam.mjs";

/**
 *
 * @param {String} server_url
 * @param {String} roomname
 * @param {Y.Doc} doc
 * @returns
 */
export function new_websocket_provider(server_url, roomname, doc) {
  return new WebsocketProvider(server_url, roomname, doc);
}

/**
 *
 * @param {WebsocketProvider} websocket_provider
 * @param {(isSynced: boolean) => any} handler
 */
export function on_sync(websocket_provider, handler) {
  websocket_provider.on("sync", handler);
}

/**
 *
 * @param {WebsocketProvider} websocket_provider
 * @param {(status: ConnectionStatus$) => void} handler
 */
export function on_status(websocket_provider, handler) {
  websocket_provider.on("status", (event) => {
    if (event.status == "disconnected")
      handler(ConnectionStatus$Disconnected());
    else if (event.status == "connecting")
      handler(ConnectionStatus$Connecting());
    else handler(ConnectionStatus$Connected());
  });
}

/**
 *
 * @param {Y.Doc} doc
 * @param {(update: BitArray, origin: any, doc: Y.Doc, transaction: Y.Transaction) => void} handler
 */
export function on_update(doc, handler) {
  doc.on("update", (update, origin, doc, transaction) =>
    handler(BitArray$BitArray(update), origin, doc, transaction),
  );
}
