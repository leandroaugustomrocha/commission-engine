import { LightningElement } from "lwc";
import simulate from "@salesforce/apex/CommissionSimulatorController.simulate";
import CURRENCY_CODE from "@salesforce/i18n/currency";

const GENERIC_ERROR = "Não foi possível simular a comissão. Tente novamente.";

function todayIso() {
  const now = new Date();
  // toISOString is UTC; shift by the offset so "today" is the user's local date
  return new Date(now.getTime() - now.getTimezoneOffset() * 60000)
    .toISOString()
    .slice(0, 10);
}

export default class CommissionSimulator extends LightningElement {
  amount;
  closeDate = todayIso();
  result;
  error;
  isLoading = false;
  currencyCode = CURRENCY_CODE;

  get isSimulateDisabled() {
    return this.isLoading || !(Number(this.amount) > 0);
  }

  get hasCommission() {
    return this.result?.hasCommission === true;
  }

  get noCommission() {
    return this.result?.hasCommission === false;
  }

  get minAmount() {
    return this.result?.minAmount ?? 0;
  }

  get hasMaxAmount() {
    return (
      this.result?.maxAmount !== null && this.result?.maxAmount !== undefined
    );
  }

  handleAmountChange(event) {
    this.amount = event.target.value;
  }

  handleCloseDateChange(event) {
    this.closeDate = event.target.value;
  }

  async handleSimulate() {
    this.isLoading = true;
    this.result = undefined;
    this.error = undefined;
    try {
      this.result = await simulate({
        amount: Number(this.amount),
        closeDate: this.closeDate
      });
    } catch (e) {
      this.error = e?.body?.message || GENERIC_ERROR;
    } finally {
      this.isLoading = false;
    }
  }
}
