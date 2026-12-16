// The switches of the Experimental screen: each with its preference key, its title and the description of each
// state. They are SwitchDefs, the observed object Settings uses, so its rows show them as they are.
import { SwitchDef } from '../settings/SettingsDefs';

export class ExperimentalSwitches {
  alphabetical: SwitchDef = new SwitchDef('exp_alphabetical', 'order_alphabetically',
    $r('app.string.order_alphabetically_title'), $r('app.string.order_alphabetically_description_on'),
    $r('app.string.order_alphabetically_description_off'));
  daysMilestones: SwitchDef = new SwitchDef('exp_days_milestones', 'days_milestones',
    $r('app.string.days_milestones_title'), $r('app.string.days_milestones_description_on'),
    $r('app.string.days_milestones_description_off'));
  unbirthdays: SwitchDef = new SwitchDef('exp_unbirthdays', 'unbirthdays',
    $r('app.string.unbirthdays_title'), $r('app.string.unbirthdays_description_on'),
    $r('app.string.unbirthdays_description_off'));
  contactsFullName: SwitchDef = new SwitchDef('exp_contacts_full_name', 'contacts_full_name',
    $r('app.string.contacts_full_name_title'), $r('app.string.contacts_full_name_description_on'),
    $r('app.string.contacts_full_name_description_off'));
  replaceOnConflict: SwitchDef = new SwitchDef('exp_replace_conflict', 'replace_on_conflict',
    $r('app.string.replace_on_conflict_title'), $r('app.string.replace_on_conflict_description_on'),
    $r('app.string.replace_on_conflict_description_off'));

  all(): SwitchDef[] {
    return [this.alphabetical, this.daysMilestones, this.unbirthdays, this.contactsFullName,
      this.replaceOnConflict];
  }
}
