#!/usr/bin/env bash
set -euo pipefail
bash "$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)/../_shared/scaffold_app.sh"

mkdir -p lib/features/cart
cat > lib/features/cart/cart_total.dart <<'DART'
/// Total price of the cart, in cents.
int cartTotal(List<int> pricesInCents) {
  var total = 0;
  for (var i = 1; i < pricesInCents.length; i++) {
    total += pricesInCents[i];
  }
  return total;
}
DART
git add -A
git -c user.email=eval@fledge.test -c user.name=eval commit -qm "feat(cart): total"
