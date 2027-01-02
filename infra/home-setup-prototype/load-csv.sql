create table if not exists sample_transactions (
  occurred_at timestamptz not null, account text not null, type text not null,
  category text, amount numeric(18,2) not null, currency char(3) not null
);
begin;
truncate sample_transactions;
\copy sample_transactions from '/kit/sample.csv' with (format csv, header true)
commit;
select currency, count(*), sum(amount) from sample_transactions group by currency order by currency;
