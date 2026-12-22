# Manage explicitly configured Linux service accounts.
class profile::users (
  Hash[Pattern[/\A[a-z_][a-z0-9_-]*\z/], Struct[{'uid' => Integer[100, 65534], 'shell' => String[1]}]] $accounts,
) {
  $accounts.each |String $username, Hash $account| {
    user { $username:
      ensure     => present,
      uid        => $account['uid'],
      shell      => $account['shell'],
      managehome => false,
    }
  }
}
