// The switches of the Settings screen: each with its preference key, its title and the description of each state.
// An observed object, so a row shows the new state as soon as the screen changes it.

@ObservedV2
export class SwitchDef {
  eid: string;
  key: string;
  title: Resource;
  descOn: Resource;
  descOff: Resource;
  @Trace on: boolean = false;

  constructor(eid: string, key: string, title: Resource, descOn: Resource, descOff: Resource) {
    this.eid = eid;
    this.key = key;
    this.title = title;
    this.descOn = descOn;
    this.descOff = descOff;
  }
}

export class SettingsSwitches {
  onlyFavorites: SwitchDef = new SwitchDef('set_only_favorites', 'notification_only_favorites',
    $r('app.string.notification_only_favorites'), $r('app.string.notification_only_favorites_description_on'),
    $r('app.string.notification_only_favorites_description_off'));
  additionalFavorites: SwitchDef = new SwitchDef('set_additional_favorites', 'additional_only_favorites',
    $r('app.string.additional_notification_only_favorites'),
    $r('app.string.additional_notification_only_favorites_description_on'),
    $r('app.string.additional_notification_only_favorites_description_off'));
  grouped: SwitchDef = new SwitchDef('set_grouped', 'grouped_notifications',
    $r('app.string.grouped_notifications_title'), $r('app.string.grouped_notifications_description_on'),
    $r('app.string.grouped_notifications_description_off'));
  separate: SwitchDef = new SwitchDef('set_separate_time', 'additional_notification_separate',
    $r('app.string.additional_notification_separate_title'),
    $r('app.string.additional_notification_separate_description_on'),
    $r('app.string.additional_notification_separate_description_off'));
  weekend: SwitchDef = new SwitchDef('set_weekend', 'weekend_reminder',
    $r('app.string.weekend_reminder_title'), $r('app.string.weekend_reminder_description_on'),
    $r('app.string.weekend_reminder_description_off'));
  hideImages: SwitchDef = new SwitchDef('set_hide_images', 'hide_images',
    $r('app.string.hide_images'), $r('app.string.hide_images_description_on'),
    $r('app.string.hide_images_description_off'));
  surnameFirst: SwitchDef = new SwitchDef('set_surname_first', 'surname_first',
    $r('app.string.surname_first'), $r('app.string.surname_first_description_on'),
    $r('app.string.surname_first_description_off'));
  disableAstrology: SwitchDef = new SwitchDef('set_disable_astrology', 'disable_astrology',
    $r('app.string.disable_astrology_title'), $r('app.string.disable_astrology_description_on'),
    $r('app.string.disable_astrology_description_off'));
  advancedOverview: SwitchDef = new SwitchDef('set_advanced_overview', 'advanced_overview',
    $r('app.string.advanced_overview_title'), $r('app.string.advanced_overview_description_on'),
    $r('app.string.advanced_overview_description_off'));
  feb28: SwitchDef = new SwitchDef('set_feb28', 'leap_year_feb28',
    $r('app.string.feb29_assignment_title'), $r('app.string.feb29_assignment_description_on'),
    $r('app.string.feb29_assignment_description_off'));
  deleteSearch: SwitchDef = new SwitchDef('set_delete_search', 'delete_search',
    $r('app.string.delete_search_title'), $r('app.string.delete_search_description_on'),
    $r('app.string.delete_search_description_off'));
  vibration: SwitchDef = new SwitchDef('set_vibration', 'vibration',
    $r('app.string.vibration_name'), $r('app.string.vibration_description_on'),
    $r('app.string.vibration_description_off'));
  hideScroll: SwitchDef = new SwitchDef('set_hide_scroll', 'hide_scroll',
    $r('app.string.hide_on_scroll_title'), $r('app.string.hide_on_scroll_description_on'),
    $r('app.string.hide_on_scroll_description_off'));
  autoExport: SwitchDef = new SwitchDef('set_auto_export', 'auto_export',
    $r('app.string.auto_export_title'), $r('app.string.auto_export_description_on'),
    $r('app.string.auto_export_description_off'));
  angryBird: SwitchDef = new SwitchDef('set_angry_bird', 'angry_bird',
    $r('app.string.angry_bird_title'), $r('app.string.angry_bird_description_on'),
    $r('app.string.angry_bird_description_off'));

  all(): SwitchDef[] {
    return [this.onlyFavorites, this.additionalFavorites, this.grouped, this.separate, this.weekend,
      this.hideImages, this.surnameFirst, this.disableAstrology, this.advancedOverview, this.feb28,
      this.deleteSearch, this.vibration, this.hideScroll, this.autoExport, this.angryBird];
  }
}
