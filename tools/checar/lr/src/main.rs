use mlua::prelude::*;
use std::path::Path;
fn main() -> LuaResult<()> {
    let lua = Lua::new();
    let g = lua.globals();
    g.set("py_ler", lua.create_function(|_, p: String| Ok(std::fs::read_to_string(&p).unwrap_or_default()))?)?;
    g.set("py_existe", lua.create_function(|_, p: String| Ok(Path::new(&p).exists()))?)?;
    g.set("py_isdir", lua.create_function(|_, p: String| Ok(Path::new(&p).is_dir()))?)?;
    g.set("luau_load", lua.create_function(|lua, (src, nome, env): (String, String, LuaTable)| {
        match lua.load(&src).set_name(nome).set_environment(env).into_function() {
            Ok(f) => Ok((Some(f), None)),
            Err(e) => Ok((None, Some(e.to_string()))),
        }
    })?)?;
    for a in std::env::args().skip(1) {
        let s = std::fs::read_to_string(&a).expect("arquivo");
        if let Err(e) = lua.load(&s).set_name(a.clone()).exec() { println!("ERRO em {}: {}", a, e); }
    }
    Ok(())
}
