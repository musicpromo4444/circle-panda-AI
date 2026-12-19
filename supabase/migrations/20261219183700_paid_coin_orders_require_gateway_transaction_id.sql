alter table public.coin_purchase_orders
  add constraint coin_purchase_orders_paid_requires_gateway_id
  check (
    status <> 'paid'
    or nullif(btrim(gateway_transaction_id), '') is not null
  ) not valid;

alter table public.coin_purchase_orders
  validate constraint coin_purchase_orders_paid_requires_gateway_id;
