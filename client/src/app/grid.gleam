import gleam/option.{type Option, None}
import gleam/result
import iv.{type Array}

pub type Grid {
  Grid(array: Array(Option(Int)))
}

pub fn boxes(grid: Grid) -> Array(Array(Option(Int))) {
  iv.index_fold(
    grid.array,
    iv.repeat(iv.repeat(None, 9), 9),
    fn(state, tile, idx) {
      let x = idx % 9
      let y = idx / 9
      let box_x = x / 3
      let box_y = y / 3
      let cell_x = x % 3
      let cell_y = y % 3
      iv.get(state, box_y * 3 + box_x)
      |> result.try(iv.set(_, cell_y * 3 + cell_x, tile))
      |> result.try(iv.set(state, box_y * 3 + box_x, _))
      |> result.unwrap(state)
    },
  )
}
