///|
test "scalar imports and exports use the Wasm function index space" {
  let wasm_module = @wasm_types.Module::Module()
  wasm_module.types.push(@wasm_types.SubType::func([], [F64]))
  wasm_module.types.push(@wasm_types.SubType::func([I64], [I64]))
  wasm_module.types.push(@wasm_types.SubType::func([I32, I32], [I32]))
  wasm_module.imports.push({
    mod_name: "env",
    name: "now",
    desc: @wasm_types.ImportDesc::Func(0),
  })
  wasm_module.funcs.push(2)
  wasm_module.funcs.push(1)
  wasm_module.exports.push({
    name: "add",
    desc: @wasm_types.ExportDesc::Func(1),
  })

  let abi = project_host_abi(wasm_module)

  inspect(abi.schema_version, content="1")
  inspect(abi.imports.length(), content="1")
  inspect(abi.exports.length(), content="1")
  inspect(abi.types.length(), content="0")
  inspect(abi.features.length(), content="0")
  inspect(abi.imports[0].stable_text(), content="func import env.now()->(f64)")
  inspect(
    abi.exports[0].stable_text(),
    content="func export add(i32,i32)->(i32)",
  )
}

///|
test "value types map without erasing unsupported variants" {
  inspect(map_value_type(I32, [0, 1]).stable_text(), content="i32")
  inspect(map_value_type(I64, [0, 1]).stable_text(), content="i64")
  inspect(map_value_type(F32, [0, 1]).stable_text(), content="f32")
  inspect(map_value_type(F64, [0, 1]).stable_text(), content="f64")
  inspect(map_value_type(V128, [0, 1]).stable_text(), content="v128")
  inspect(map_value_type(ExternRef, [0, 1]).stable_text(), content="externref")
  inspect(map_value_type(RefExtern, [0, 1]).stable_text(), content="externref")
  inspect(map_value_type(FuncRef, [0, 1]).stable_text(), content="funcref")
  inspect(
    map_value_type(RefStruct(1), [0, 7]).stable_text(),
    content="ref type[7]",
  )
  inspect(
    map_value_type(RefNullArray(1), [0, 7]).stable_text(),
    content="ref null type[7]",
  )
  inspect(
    map_value_type(AnyRef, [0, 1]).stable_text(),
    content="unknown(value_type.anyref)",
  )
}

///|
test "function index lookup covers imported defined and invalid indices" {
  let wasm_module = @wasm_types.Module::Module()
  wasm_module.types.push(@wasm_types.SubType::func([], [F64]))
  wasm_module.types.push(@wasm_types.SubType::func([], [I64]))
  wasm_module.types.push(@wasm_types.SubType::func([], [I32]))
  wasm_module.imports.push({
    mod_name: "clock",
    name: "now",
    desc: @wasm_types.ImportDesc::Func(0),
  })
  wasm_module.imports.push({
    mod_name: "clock",
    name: "ticks",
    desc: @wasm_types.ImportDesc::Func(1),
  })
  wasm_module.funcs.push(2)
  let imported_types = imported_function_types(wasm_module)

  guard function_type_at_index(wasm_module, imported_types, 0)
    is Some(first_import) else {
    fail("expected first imported function type")
  }
  guard function_type_at_index(wasm_module, imported_types, 1)
    is Some(second_import) else {
    fail("expected second imported function type")
  }
  guard function_type_at_index(wasm_module, imported_types, 2) is Some(defined) else {
    fail("expected defined function type")
  }
  debug_inspect(first_import.results, content="<ReadOnlyArray: [F64]>")
  debug_inspect(second_import.results, content="<ReadOnlyArray: [I64]>")
  debug_inspect(defined.results, content="<ReadOnlyArray: [I32]>")
  assert_true(function_type_at_index(wasm_module, imported_types, -1) is None)
  assert_true(function_type_at_index(wasm_module, imported_types, 3) is None)
}

///|
test "an exported imported function keeps its imported signature" {
  let wasm_module = @wasm_types.Module::Module()
  wasm_module.types.push(@wasm_types.SubType::func([], [F64]))
  wasm_module.imports.push({
    mod_name: "clock",
    name: "now",
    desc: @wasm_types.ImportDesc::Func(0),
  })
  wasm_module.exports.push({
    name: "public_now",
    desc: @wasm_types.ExportDesc::Func(0),
  })

  let abi = project_host_abi(wasm_module)
  inspect(
    abi.exports[0].stable_text(),
    content="func export public_now()->(f64)",
  )
}

///|
test "all typed refs preserve canonical identity and nullability" {
  let canonical = [9]
  inspect(
    map_value_type(RefFuncTyped(0), canonical).stable_text(),
    content="ref type[9]",
  )
  inspect(
    map_value_type(RefNullFuncTyped(0), canonical).stable_text(),
    content="ref null type[9]",
  )
  inspect(
    map_value_type(RefStruct(0), canonical).stable_text(),
    content="ref type[9]",
  )
  inspect(
    map_value_type(RefNullStruct(0), canonical).stable_text(),
    content="ref null type[9]",
  )
  inspect(
    map_value_type(RefArray(0), canonical).stable_text(),
    content="ref type[9]",
  )
  inspect(
    map_value_type(RefNullArray(0), canonical).stable_text(),
    content="ref null type[9]",
  )
  inspect(
    map_value_type(RefStruct(-1), canonical).stable_text(),
    content="unknown(types[-1])",
  )
  inspect(
    map_value_type(RefNullArray(1), canonical).stable_text(),
    content="unknown(types[1])",
  )
}

///|
test "MoonBit make_closure import is recorded as a feature" {
  let wasm_module = @wasm_types.Module::Module()
  wasm_module.types.push(
    @wasm_types.SubType::func([FuncRef, ExternRef], [FuncRef]),
  )
  wasm_module.imports.push({
    mod_name: "moonbit:ffi",
    name: "make_closure",
    desc: @wasm_types.ImportDesc::Func(0),
  })

  let abi = project_host_abi(wasm_module)

  debug_inspect(abi.features, content="[\"moonbit.make_closure\"]")
}

///|
test "MoonBit make_closure feature requires a function import" {
  let wasm_module = @wasm_types.Module::Module()
  wasm_module.imports.push({
    mod_name: "moonbit:ffi",
    name: "make_closure",
    desc: @wasm_types.ImportDesc::Global(@wasm_types.GlobalType::{
      value_type: I32,
      mutable: false,
    }),
  })

  let abi = project_host_abi(wasm_module)

  debug_inspect(abi.features, content="[]")
}

///|
test "MoonBit externref remains opaque and uses an explicit symbolic name" {
  let default_policy = default_js_capability_policy()
  let (unnamed, unnamed_diagnostic) = classify_js_value_type(
    @model.ExternRef,
    "imports[host.echo].params[0]",
    default_policy,
  )
  debug_inspect(unnamed, content="Opaque(\"unknown\")")
  assert_true(unnamed_diagnostic is None)

  let named_policy = JsCapabilityPolicy::{
    allow_typed_gc_refs: false,
    allow_v128: false,
    externref_symbol: Some("HostToken"),
  }
  let (named, named_diagnostic) = classify_js_value_type(
    @model.ExternRef,
    "imports[host.echo].params[0]",
    named_policy,
  )
  debug_inspect(named, content="Opaque(\"HostToken\")")
  assert_true(named_diagnostic is None)
}

///|
test "MoonBit typed GC refs and v128 fail JavaScript representation by default" {
  let policy = default_js_capability_policy()
  let (_, typed_ref_diagnostic) = classify_js_value_type(
    @model.TypedRef("type[4]", false),
    "imports[host.consume].params[0]",
    policy,
  )
  let (_, v128_diagnostic) = classify_js_value_type(
    @model.V128,
    "imports[host.consume].params[1]",
    policy,
  )
  guard typed_ref_diagnostic is Some(typed_ref_error) else {
    fail("expected typed GC ref diagnostic")
  }
  guard v128_diagnostic is Some(v128_error) else {
    fail("expected v128 diagnostic")
  }
  inspect(typed_ref_error.code, content="MHA_PROJECT_UNREPRESENTABLE")
  inspect(typed_ref_error.path, content="imports[host.consume].params[0]")
  inspect(v128_error.code, content="MHA_PROJECT_UNREPRESENTABLE")
  inspect(v128_error.path, content="imports[host.consume].params[1]")
}

///|
test "MoonBit analysis diagnoses unrepresentable public boundary values" {
  let wasm_module = @wasm_types.Module::Module()
  wasm_module.types.push(
    @wasm_types.SubType::simple(
      @wasm_types.CompositeType::Struct(@wasm_types.StructType::{ fields: [], }),
    ),
  )
  wasm_module.types.push(@wasm_types.SubType::func([RefStruct(0), V128], []))
  wasm_module.imports.push({
    mod_name: "host",
    name: "consume",
    desc: @wasm_types.ImportDesc::Func(1),
  })

  let analysis = analyze_host_abi(wasm_module, default_js_capability_policy())

  inspect(analysis.abi.imports.length(), content="1")
  inspect(analysis.diagnostics.length(), content="2")
  inspect(
    analysis.diagnostics[0].path,
    content="imports[host.consume].params[0]",
  )
  inspect(
    analysis.diagnostics[1].path,
    content="imports[host.consume].params[1]",
  )
}

///|
test "MoonBit capability policy can explicitly allow typed refs and v128" {
  let policy = JsCapabilityPolicy::{
    allow_typed_gc_refs: true,
    allow_v128: true,
    externref_symbol: None,
  }
  let (typed_ref, typed_ref_diagnostic) = classify_js_value_type(
    @model.TypedRef("type[4]", true),
    "exports.value.results[0]",
    policy,
  )
  let (v128, v128_diagnostic) = classify_js_value_type(
    @model.V128,
    "exports.vector.results[0]",
    policy,
  )
  debug_inspect(typed_ref, content="Opaque(\"type[4]\")")
  debug_inspect(v128, content="Opaque(\"v128\")")
  assert_true(typed_ref_diagnostic is None)
  assert_true(v128_diagnostic is None)
}

///|
test "recursive GC projection preserves fields supertypes and finite edges" {
  let wasm_module = @wasm_types.Module::Module()
  let base_struct = @wasm_types.SubType::simple(
    @wasm_types.CompositeType::Struct(@wasm_types.StructType::{
      fields: [
        {
          storage_type: @wasm_types.StorageType::Packed(
            @wasm_types.PackedType::I8,
          ),
          mutable: false,
        },
      ],
    }),
  )
  let recursive_struct = @wasm_types.SubType::{
    final_: false,
    supertypes: [0],
    composite: @wasm_types.CompositeType::Struct(@wasm_types.StructType::{
      fields: [
        {
          storage_type: @wasm_types.StorageType::Val(RefNullStruct(1)),
          mutable: false,
        },
        {
          storage_type: @wasm_types.StorageType::Packed(
            @wasm_types.PackedType::I16,
          ),
          mutable: true,
        },
      ],
    }),
  }
  let array_type = @wasm_types.SubType::simple(
    @wasm_types.CompositeType::Array(@wasm_types.ArrayType::{
      element: {
        storage_type: @wasm_types.StorageType::Val(RefStruct(1)),
        mutable: false,
      },
    }),
  )
  let private_struct = @wasm_types.SubType::simple(
    @wasm_types.CompositeType::Struct(@wasm_types.StructType::{ fields: [], }),
  )
  let exported_function = @wasm_types.SubType::func([], [RefArray(2)])
  wasm_module.types.push(base_struct)
  wasm_module.types.push(recursive_struct)
  wasm_module.types.push(array_type)
  wasm_module.types.push(private_struct)
  wasm_module.types.push(exported_function)
  for group in [0, 1, 2, 3, 4] {
    wasm_module.type_rec_groups.push(group)
  }
  wasm_module.funcs.push(4)
  wasm_module.exports.push({
    name: "nodes",
    desc: @wasm_types.ExportDesc::Func(0),
  })

  let abi = project_host_abi(wasm_module)

  inspect(abi.types.length(), content="3")
  guard abi.types[0] is @model.Struct(base) else {
    fail("expected reachable base struct")
  }
  guard abi.types[1] is @model.Struct(recursive) else {
    fail("expected reachable recursive struct")
  }
  guard abi.types[2] is @model.Array(array) else {
    fail("expected reachable array")
  }
  inspect(base.id, content="type[0]")
  debug_inspect(base.supertypes, content="[]")
  inspect(base.final_, content="true")
  debug_inspect(base.fields[0].storage, content="PackedI8")
  inspect(base.fields[0].mutable, content="false")
  inspect(recursive.id, content="type[1]")
  debug_inspect(recursive.supertypes, content="[\"type[0]\"]")
  inspect(recursive.final_, content="false")
  inspect(recursive.fields.length(), content="2")
  debug_inspect(
    recursive.fields[0].storage,
    content="Value(TypedRef(\"type[1]\", true))",
  )
  inspect(recursive.fields[0].mutable, content="false")
  debug_inspect(recursive.fields[1].storage, content="PackedI16")
  inspect(recursive.fields[1].mutable, content="true")
  inspect(array.id, content="type[2]")
  debug_inspect(array.supertypes, content="[]")
  debug_inspect(
    array.element.storage,
    content="Value(TypedRef(\"type[1]\", false))",
  )
  inspect(array.element.mutable, content="false")
}

///|
test "non-function public ABI items produce explicit diagnostics" {
  let wasm_module = @wasm_types.Module::Module()
  let limits = @wasm_types.Limits::{ min: 1L, max: None, }
  let table = @wasm_types.TableType::{
    elem_type: ExternRef,
    limits,
    is_table64: false,
  }
  let memory = @wasm_types.MemoryType::{
    limits,
    is_memory64: false,
    is_shared: false,
    page_size_log2: 16,
  }
  let global = @wasm_types.GlobalType::{ value_type: I32, mutable: false, }
  wasm_module.imports.push({
    mod_name: "env",
    name: "table",
    desc: @wasm_types.ImportDesc::Table(table),
  })
  wasm_module.imports.push({
    mod_name: "env",
    name: "memory",
    desc: @wasm_types.ImportDesc::Memory(memory),
  })
  wasm_module.imports.push({
    mod_name: "env",
    name: "global",
    desc: @wasm_types.ImportDesc::Global(global),
  })
  wasm_module.imports.push({
    mod_name: "env",
    name: "tag",
    desc: @wasm_types.ImportDesc::Tag(0),
  })
  wasm_module.exports.push({
    name: "table",
    desc: @wasm_types.ExportDesc::Table(0),
  })
  wasm_module.exports.push({
    name: "memory",
    desc: @wasm_types.ExportDesc::Memory(0),
  })
  wasm_module.exports.push({
    name: "global",
    desc: @wasm_types.ExportDesc::Global(0),
  })
  wasm_module.exports.push({
    name: "tag",
    desc: @wasm_types.ExportDesc::Tag(0),
  })

  let analysis = analyze_host_abi(wasm_module, default_js_capability_policy())

  inspect(analysis.diagnostics.length(), content="8")
  for diagnostic in analysis.diagnostics {
    inspect(diagnostic.code, content="MHA_PROJECT_UNSUPPORTED_ITEM")
  }
  inspect(analysis.diagnostics[0].path, content="imports[env.table]")
  inspect(analysis.diagnostics[3].path, content="imports[env.tag]")
  inspect(analysis.diagnostics[4].path, content="exports[table]")
  inspect(analysis.diagnostics[7].path, content="exports[tag]")
  inspect(analysis.resources.length(), content="8")
  inspect(
    analysis.resources
    .map(fn(resource) { resource.stable_text() })
    .join("|")
    .contains("resource export global global(index=0)"),
    content="true",
  )
  inspect(
    analysis.resources
    .map(fn(resource) { resource.stable_text() })
    .join("|")
    .contains(
      "resource import env.table table(elem=externref,min=1,max=none,table64=false)",
    ),
    content="true",
  )
}

///|
test "wasm_core projects the real MoonBit recursive GC artifact" {
  let wasm_module = @wasm_adapter.parse_artifact(
    @fs.read_file_to_bytes("fixtures/artifacts/recursive.wasm"),
  )
  let analysis = analyze_host_abi(wasm_module, JsCapabilityPolicy::{
    allow_typed_gc_refs: true,
    allow_v128: false,
    externref_symbol: None,
  })
  inspect(analysis.diagnostics.length(), content="0")
  inspect(analysis.abi.exports.length(), content="2")
  inspect(
    analysis.abi.exports[0].stable_text(),
    content="func export new_node(i32)->(ref type[0])",
  )
  inspect(
    analysis.abi.exports[1].stable_text(),
    content="func export node_value(ref type[0])->(i32)",
  )
  inspect(analysis.abi.types.length(), content="1")
  guard analysis.abi.types[0] is @model.Struct(node) else {
    fail("expected the recursive Node struct")
  }
  inspect(node.id, content="type[0]")
  inspect(node.fields.length(), content="2")
  debug_inspect(node.fields[0].storage, content="Value(I32)")
  inspect(node.fields[0].mutable, content="false")
  debug_inspect(
    node.fields[1].storage,
    content="Value(TypedRef(\"type[0]\", true))",
  )
  inspect(node.fields[1].mutable, content="true")
}

///|
test "private type fast path matches full canonical projection at large boundaries" {
  for count in [1644, 2048] {
    let module_ = @wasm_types.Module::empty()
    module_.types.push(@wasm_types.SubType::func([I32, ExternRef], [I64]))
    for index in 1..<count {
      module_.types.push(
        match index % 3 {
          0 => @wasm_types.SubType::func([F64], [])
          1 => @wasm_types.SubType::simple(Struct({ fields: [], }))
          _ =>
            @wasm_types.SubType::simple(
              Array({ element: { storage_type: Val(I32), mutable: false, }, }),
            )
        },
      )
    }
    for index in 0..<count {
      module_.type_rec_groups.push(index)
    }
    module_.imports.push({ mod_name: "env", name: "f", desc: Func(0), })
    module_.exports.push({ name: "f", desc: Func(0), })
    assert_false(@wasm_adapter.host_abi_needs_type_canonicalization(module_))
    let full_map = @wasm_types.compute_canonical_type_indices(
      module_.types,
      type_rec_groups=module_.type_rec_groups,
    )
    let imported_types = imported_function_types(module_)
    let full_types = project_reachable_types(module_, imported_types, full_map)
    assert_eq(full_types.length(), 0)
    guard module_.func_type_at(0) is Some(signature) else {
      fail("expected scalar signature")
    }
    let projected = project_host_abi(module_)
    assert_eq(projected.types, full_types)
    assert_eq(
      projected.imports[0],
      project_function(Some("env"), "f", signature, full_map),
    )
    assert_eq(
      projected.exports[0],
      project_function(None, "f", signature, full_map),
    )
  }
}

///|
test "invalid public function roots keep unknown signatures and reachable GC definitions" {
  let module_ = @wasm_types.Module::empty()
  module_.types.push(@wasm_types.SubType::simple(Struct({ fields: [], })))
  module_.imports.push({ mod_name: "env", name: "gc_root", desc: Func(0), })
  module_.imports.push({ mod_name: "env", name: "missing", desc: Func(-1), })
  module_.exports.push({ name: "missing_function", desc: Func(99), })
  let abi = project_host_abi(module_)
  assert_eq(abi.types.length(), 1)
  assert_eq(
    abi.imports[0].stable_text(),
    "func import env.gc_root(unknown(imports[env.gc_root].type[0]))->()",
  )
  assert_eq(
    abi.imports[1].stable_text(),
    "func import env.missing(unknown(imports[env.missing].type[-1]))->()",
  )
  assert_eq(
    abi.exports[0].stable_text(),
    "func export missing_function(unknown(exports[missing_function].functions[99]))->()",
  )
}

///|
test "reindexed function types preserve imported and defined signatures" {
  let original = @wasm_types.Module::empty()
  original.types.push(@wasm_types.SubType::func([I32], [I32]))
  original.types.push(@wasm_types.SubType::func([I64], [I64]))
  original.imports.push({ mod_name: "env", name: "imported", desc: Func(0), })
  original.funcs.push(1)
  original.exports.push({ name: "imported", desc: Func(0), })
  original.exports.push({ name: "defined", desc: Func(1), })

  let reindexed = @wasm_types.Module::empty()
  reindexed.types.push(@wasm_types.SubType::func([], [F64]))
  reindexed.types.push(@wasm_types.SubType::func([I32], [I32]))
  reindexed.types.push(@wasm_types.SubType::func([I64], [I64]))
  reindexed.imports.push({ mod_name: "env", name: "imported", desc: Func(1), })
  reindexed.funcs.push(2)
  reindexed.exports.push({ name: "imported", desc: Func(0), })
  reindexed.exports.push({ name: "defined", desc: Func(1), })

  assert_eq(project_host_abi(original), project_host_abi(reindexed))
}

///|
test "multiple function imports and exports ignore non-function imports and keep invalid diagnostics" {
  let module_ = @wasm_types.Module::empty()
  module_.types.push(@wasm_types.SubType::func([], [F64]))
  module_.types.push(@wasm_types.SubType::func([I32], [I64]))
  module_.types.push(@wasm_types.SubType::func([I32, I32], [I32]))
  module_.imports.push({
    mod_name: "env",
    name: "global",
    desc: Global(@wasm_types.GlobalType::{ value_type: I32, mutable: false, }),
  })
  module_.imports.push({ mod_name: "env", name: "first", desc: Func(0), })
  module_.imports.push({ mod_name: "env", name: "second", desc: Func(1), })
  module_.funcs.push(2)
  module_.funcs.push(0)
  module_.exports.push({ name: "imported_second", desc: Func(1), })
  module_.exports.push({ name: "defined_first", desc: Func(2), })
  module_.exports.push({ name: "defined_second", desc: Func(3), })
  module_.exports.push({ name: "negative", desc: Func(-1), })
  module_.exports.push({ name: "missing", desc: Func(99), })

  let abi = project_host_abi(module_)

  assert_eq(abi.imports.length(), 2)
  assert_eq(abi.exports.length(), 5)
  assert_eq(abi.imports[0].stable_text(), "func import env.first()->(f64)")
  assert_eq(abi.imports[1].stable_text(), "func import env.second(i32)->(i64)")
  let expected_exports = [
    ("defined_first", "func export defined_first(i32,i32)->(i32)"),
    ("defined_second", "func export defined_second()->(f64)"),
    ("imported_second", "func export imported_second(i32)->(i64)"),
    (
      "missing", "func export missing(unknown(exports[missing].functions[99]))->()",
    ),
    (
      "negative", "func export negative(unknown(exports[negative].functions[-1]))->()",
    ),
  ]
  for expected in expected_exports {
    let (name, text) = expected
    let mut found = false
    for exported in abi.exports {
      if exported.name == name {
        assert_eq(exported.stable_text(), text)
        found = true
      }
    }
    assert_true(found)
  }
}

///|
test "typed GC projection deduplicates canonical IDs without reordering definitions" {
  let module_ = @wasm_types.Module::empty()
  let struct_type = @wasm_types.SubType::simple(
    Struct({ fields: [{ storage_type: Val(I32), mutable: false, }], }),
  )
  module_.types.push(struct_type)
  module_.types.push(struct_type)
  module_.types.push(
    @wasm_types.SubType::func([RefStruct(0), RefNullStruct(1)], []),
  )
  for group in [0, 1, 2] {
    module_.type_rec_groups.push(group)
  }
  module_.imports.push({ mod_name: "env", name: "consume", desc: Func(2), })

  let abi = project_host_abi(module_)

  assert_eq(abi.types.length(), 1)
  guard abi.types[0] is @model.Struct(definition) else {
    fail("expected one canonical struct definition")
  }
  assert_eq(definition.id, "type[0]")
  assert_eq(abi.imports[0].params[0].stable_text(), "ref type[0]")
  assert_eq(abi.imports[0].params[1].stable_text(), "ref null type[0]")
}
