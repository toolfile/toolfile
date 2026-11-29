//! Reads the `.toolfile` settings that apply to a directory, as `SPEC.md` in
//! <https://github.com/toolfile/toolfile> defines them.

use std::path::{Path, PathBuf};
use std::{env, fmt, fs, io};

pub use toml::{Table, Value};

/// The name of a toolfile.
pub const FILE: &str = ".toolfile";

/// A toolfile that could not be read, or that is not a valid toolfile.
#[derive(Debug)]
pub struct Error {
    pub path: PathBuf,
    pub message: String,
}

impl Error {
    fn new(path: &Path, message: impl fmt::Display) -> Self {
        Error { path: path.to_path_buf(), message: message.to_string() }
    }
}

impl fmt::Display for Error {
    fn fmt(&self, f: &mut fmt::Formatter<'_>) -> fmt::Result {
        write!(f, "{}: {}", self.path.display(), self.message)
    }
}

impl std::error::Error for Error {}

/// The settings for `dir`: every `.toolfile` from it up to the home directory
/// (or the root), over `~/.toolfile`, merged so that the nearest file wins.
pub fn load(dir: impl AsRef<Path>) -> Result<Table, Error> {
    let home = env::var_os("HOME").or_else(|| env::var_os("USERPROFILE")).map(PathBuf::from);
    load_in(dir.as_ref(), home.as_deref())
}

fn load_in(dir: &Path, home: Option<&Path>) -> Result<Table, Error> {
    let home = home.and_then(|home| fs::canonicalize(home).ok());
    let start = fs::canonicalize(dir).map_err(|error| Error::new(dir, error))?;
    let dirs: Vec<&Path> = start.ancestors().take_while(|each| Some(*each) != home.as_deref()).collect();
    let user_file = home.as_ref().map(|home| home.join(FILE));
    let files = user_file.iter().cloned().chain(dirs.iter().rev().map(|each| each.join(FILE)));

    let mut merged = Table::new();
    for file in files {
        let text = match fs::read_to_string(&file) {
            Ok(text) => text,
            Err(error) if error.kind() == io::ErrorKind::NotFound => continue,
            Err(error) => return Err(Error::new(&file, error)),
        };
        let table: Table = toml::from_str(&text).map_err(|error| Error::new(&file, error))?;
        table.values().try_for_each(check).map_err(|message| Error::new(&file, message))?;
        if Some(&file) == user_file.as_ref() && table.contains_key("issue_tracker") {
            return Err(Error::new(&file, "issue_tracker belongs to a repository, not to the user file"));
        }
        merge(&mut merged, table);
    }
    Ok(merged)
}

fn check(value: &Value) -> Result<(), String> {
    match value {
        Value::Float(_) | Value::Datetime(_) => Err(format!("a {} value is not allowed; use a string", value.type_str())),
        Value::Array(items) => items.iter().try_for_each(check),
        Value::Table(table) => table.values().try_for_each(check),
        _ => Ok(()),
    }
}

fn merge(base: &mut Table, over: Table) {
    for (key, value) in over {
        match (base.get_mut(&key), value) {
            (Some(Value::Table(below)), Value::Table(value)) => merge(below, value),
            (_, value) => {
                base.insert(key, value);
            }
        }
    }
}

#[cfg(test)]
mod tests {
    use super::*;

    #[test]
    fn cases() {
        let cases: serde_json::Value = serde_json::from_str(include_str!("../../../tests/cases.json")).unwrap();
        for (number, case) in cases.as_array().unwrap().iter().enumerate() {
            let name = case["name"].as_str().unwrap();
            let root = env::temp_dir().join(format!("toolfile-{}-{number}", std::process::id()));
            let _ = fs::remove_dir_all(&root);
            for (file, text) in case["files"].as_object().unwrap() {
                let path = root.join(file);
                fs::create_dir_all(path.parent().unwrap()).unwrap();
                fs::write(path, text.as_str().unwrap()).unwrap();
            }
            let dir = root.join(case["dir"].as_str().unwrap());
            fs::create_dir_all(root.join("home")).unwrap();
            fs::create_dir_all(&dir).unwrap();
            let read = load_in(&dir, Some(&root.join("home")));
            fs::remove_dir_all(&root).unwrap();
            if case.get("error").is_some() {
                assert!(read.is_err(), "{name}: expected an error, read {read:?}");
            } else {
                let read = serde_json::to_value(read.unwrap_or_else(|error| panic!("{name}: {error}"))).unwrap();
                assert_eq!(read, case["expected"], "{name}");
            }
        }
    }
}
