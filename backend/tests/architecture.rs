//! Vigila las dependencias entre capas que pide el enunciado.

use std::{fs, path::Path};

fn assert_layer_avoids(layer: &str, forbidden: &[&str]) {
    let dir = Path::new(env!("CARGO_MANIFEST_DIR"))
        .join("src")
        .join(layer);
    let mut checked = 0;
    for entry in fs::read_dir(dir).unwrap() {
        let path = entry.unwrap().path();
        let source = fs::read_to_string(&path).unwrap();
        for (number, line) in source.lines().enumerate() {
            let code = line.split("//").next().unwrap();
            for name in forbidden {
                assert!(
                    !code.contains(name),
                    "{}:{} usa {name}",
                    path.display(),
                    number + 1
                );
            }
        }
        checked += 1;
    }
    assert!(checked > 0, "no se revisó ningún archivo de {layer}");
}

#[test]
fn business_does_not_depend_on_infrastructure() {
    assert_layer_avoids(
        "business",
        &["axum", "sqlx", "crate::presentation", "crate::persistence"],
    );
}

#[test]
fn presentation_and_persistence_do_not_know_each_other() {
    assert_layer_avoids("presentation", &["sqlx", "crate::persistence"]);
    assert_layer_avoids("persistence", &["axum", "crate::presentation"]);
}
