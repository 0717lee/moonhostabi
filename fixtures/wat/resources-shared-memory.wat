(module
  (import "env" "shared_memory" (memory $host_shared_memory 1 3 shared))
  (export "imported_shared_memory" (memory $host_shared_memory))
  (memory (export "shared_memory") 1 3 shared)
  (func (export "read_host_shared_memory") (param i32) (result i32)
    (i32.load8_u (local.get 0)))
  (func (export "write_host_shared_memory") (param i32 i32)
    (i32.store8 (local.get 0) (local.get 1)))
)
