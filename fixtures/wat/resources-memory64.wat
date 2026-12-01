(module
  (import "env" "memory64" (memory $host_memory64 i64 1 3))
  (export "imported_memory64" (memory $host_memory64))
  (memory (export "memory64") i64 1 3)
  (func (export "read_host_memory64") (param i64) (result i32)
    (i32.load8_u (local.get 0)))
  (func (export "write_host_memory64") (param i64 i32)
    (i32.store8 (local.get 0) (local.get 1)))
)
