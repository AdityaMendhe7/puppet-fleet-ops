# Deliberately absent. Run only in the disposable lab with --noop.
$required = lookup('fleet::drill_missing', String[1])
notice($required)
