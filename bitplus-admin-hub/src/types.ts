// Shapes returned by the Go API. Money and percentages arrive as decimal strings.

export type Currency = 'USD' | 'USDT';
export type Decimal = string;

export interface User {
  id: number;
  phone: string;
  full_name: string;
  email: string;
  role: 'customer' | 'admin';
  enabled: boolean;
  bio: string;
  evc_number: string;
  edahab_number: string;
  usdt_token: string;
  salaam_account: string;
  dahabshiil_account: string;
  created_at: string;
}

export interface Rate {
  currency: Currency;
  rate: Decimal;
  broker_rate: Decimal;
  description: string;
}

export interface Gateway {
  id: number;
  gateway: string;
  logo: string;
  number: string;
  manual_script: string;
  payment_type: Currency;
  enabled: boolean;
  /** manual = staff verify the payment; waafi = the server prompts the customer's phone. */
  provider: 'manual' | 'waafi';
}

export interface Tx {
  id: number;
  code: string;
  full_name: string;
  number: string;
  from_exchange: Currency;
  to_exchange: Currency;
  amount: Decimal;
  rate: Decimal;
  broker_rate: Decimal;
  service_fee: Decimal;
  broker_fee: Decimal;
  balance: Decimal;
  from_name: string;
  from_number: string;
  from_network: string;
  to_name: string;
  to_number: string;
  to_network: string;
  gateway_name: string;
  gateway_number: string;
  manual_script: string;
  exchange_status: string;
  created_at: string;
}

export interface TxHistory {
  id: number;
  status: string;
  notification_text: string;
  created_at: string;
}

export interface TxDetail {
  transaction: Tx;
  history: TxHistory[];
  allowed_statuses: string[];
  payments: Payment[];
  can_request_payment: boolean;
}

export interface Payment {
  id: number;
  reference_id: string;
  payer_account: string;
  amount: Decimal;
  currency: Currency;
  state: 'PENDING' | 'APPROVED' | 'FAILED' | 'UNKNOWN';
  provider_transaction_id: string;
  message: string;
  created_at: string;
}

export interface Notice {
  id: number;
  transaction_id: number | null;
  title: string;
  body: string;
  seen: boolean;
  created_at: string;
  /** Recipient, present in the admin listing. */
  full_name: string;
  phone: string;
}

export interface Account {
  id: number;
  name: string;
  currency: Currency;
  status: string;
  balance: Decimal;
}

export interface AccountTx {
  id: number;
  code: string;
  account_name: string;
  type: 'Deposit' | 'Withdraw';
  amount: Decimal;
  new_balance: Decimal;
  remarks: string;
  bit_transaction_id: number | null;
  reverses_id: number | null;
  canceled_at: string | null;
  created_at: string;
}

export interface LedgerEntry {
  id: number;
  account_name: string;
  transaction_code: string;
  debit: Decimal;
  credit: Decimal;
  balance: Decimal;
  created_at: string;
}

export interface Stats {
  total_users: number;
  total_accounts: number;
  total_transactions: number;
  pending: number;
  payment_verification: number;
  processing: number;
  completed: number;
  total_exchanged: Decimal;
  service_fees: Decimal;
  broker_profit: Decimal;
}

export type AppConfig = Record<string, string>;
