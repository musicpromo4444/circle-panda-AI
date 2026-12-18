create unique index if not exists coin_purchase_orders_gateway_transaction_id_key
  on public.coin_purchase_orders (gateway_transaction_id)
  where gateway_transaction_id is not null;
