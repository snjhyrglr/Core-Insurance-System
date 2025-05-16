import { Controller } from '@hotwired/stimulus';

export default class extends Controller {
  static targets = ['mark', 'disabler'];

  connect() {
    let disabler = this.disablerTarget;
    let mark = this.markTarget;

    this.disable(disabler, mark)
  }

  runDisabler(e) {
    let mark = this.markTarget;
    
    this.disable(e.target, mark);
  }

  disable(e, mark) {
    if (e.checked) {
      mark.disabled = true;
    } else {
      mark.disabled = false;
    }
  }


};
