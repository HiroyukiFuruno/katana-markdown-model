#[test]
fn repository_ast_lint() {
    katana_ast_lint::KatanaAstLint::from_workspace().assert_clean();
}

#[test]
fn shared_ast_gate_detects_file_and_function_length() {
    use katana_ast_lint::KatanaAstLint;
    use katana_ast_lint::config::{KalConfig, RuleConfig};

    let fixture = tempfile::tempdir().unwrap();
    std::fs::write(
        fixture.path().join("source.rs"),
        "#[cfg(test)]\nmod tests;\nfn long() {\n\n}\nfn after_tests() {}\n",
    )
    .unwrap();
    let mut config = KalConfig {
        source_roots: vec![fixture.path().to_path_buf()],
        ..Default::default()
    };
    for (rule, threshold) in [("file-length", 3), ("function-length", 1)] {
        config.rules.insert(
            rule.to_string(),
            RuleConfig {
                threshold: Some(threshold),
                ..RuleConfig::default()
            },
        );
    }
    let violations = KatanaAstLint::with_config(config).violations();
    assert_eq!(violations.len(), 2);
    assert!(violations.iter().any(|v| v.message.contains("current: 4")));
    assert!(violations.iter().any(|v| v.message.contains("`long`")));
}
