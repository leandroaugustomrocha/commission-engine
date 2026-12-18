import { LightningElement, api, wire } from "lwc";
import { refreshApex } from "@salesforce/apex";
import { notifyRecordUpdateAvailable } from "lightning/uiRecordApi";
import { ShowToastEvent } from "lightning/platformShowToastEvent";
import getSummary from "@salesforce/apex/PayoutBatchController.getSummary";
import runAction from "@salesforce/apex/PayoutBatchController.runAction";
import CURRENCY_CODE from "@salesforce/i18n/currency";

const ACTION_LABELS = {
  prepare: "Preparar lote",
  approve: "Aprovar",
  markPaid: "Marcar como pago",
  export: "Enviar ao ERP"
};

// export only queues the ERP call, so its toast must not say it is done
const SUCCESS_MESSAGES = {
  export:
    "Envio ao ERP iniciado. O status muda para Exported quando o ERP confirmar."
};

const GENERIC_ERROR = "Não foi possível concluir a ação. Tente novamente.";

export default class PayoutBatchActions extends LightningElement {
  @api recordId;
  summary;
  error;
  isLoading = false;
  currencyCode = CURRENCY_CODE;
  wiredSummary;

  @wire(getSummary, { batchId: "$recordId" })
  wiredGetSummary(result) {
    this.wiredSummary = result;
    this.summary = result.data;
    this.error = result.error ? messageOf(result.error) : undefined;
  }

  get actionLabel() {
    return ACTION_LABELS[this.summary?.nextAction];
  }

  get hasNoAction() {
    return this.summary && !this.actionLabel;
  }

  async handleAction() {
    const action = this.summary.nextAction;
    this.isLoading = true;
    try {
      await runAction({ batchId: this.recordId, action });
      await refreshApex(this.wiredSummary);
      await notifyRecordUpdateAvailable([{ recordId: this.recordId }]);
      this.toast(
        "success",
        "Sucesso",
        SUCCESS_MESSAGES[action] ?? `${ACTION_LABELS[action]}: concluído.`
      );
    } catch (e) {
      this.toast("error", "Erro", messageOf(e));
    } finally {
      this.isLoading = false;
    }
  }

  toast(variant, title, message) {
    this.dispatchEvent(new ShowToastEvent({ variant, title, message }));
  }
}

function messageOf(error) {
  return error?.body?.message || GENERIC_ERROR;
}
