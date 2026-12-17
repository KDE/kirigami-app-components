/*
 * SPDX-FileCopyrightText: 2011-2014 Sebastian Kügler <sebas@kde.org>
 * SPDX-FileCopyrightText: 2021 Devin Lin <devin@kde.org>
 * SPDX-FileCopyrightText: 2026 Marco Martin <mart@kde.org>
 * SPDX-License-Identifier: LGPL-2.0-or-later
*/

pragma ComponentBehavior: Bound

import QtQuick
import QtQuick.Layouts
import org.kde.ki18n
import org.kde.kirigami as Kirigami
import org.kde.kirigami.settings

ColumnLayout {
    id: root

    required property QtObject controller
    required property list<SettingsModule> filteredModules

    signal moduleSelected(SettingsModule module)

    spacing: 0
    width: parent.width

    function focusSearch() {
        searchField.forceActiveFocus();
    }

    function focusResult(index: int): void {
        modulesRepeater.itemAt(index).forceActiveFocus();
    }

    KI18nContext {
        id: _tr
        translationDomain: "kirigami-app-components"
    }

    Kirigami.Form {
        Layout.fillWidth: true

        Kirigami.FormGroup {
            Kirigami.FormEntry {
                // search bar
                contentItem: Kirigami.SearchField {
                    id: searchField
                    Layout.fillWidth: true
                    Layout.margins: Kirigami.Units.largeSpacing
                    autoAccept: false
                    onAccepted: root.controller.acceptSearch()
                    Keys.onDownPressed: nextItemInFocusChain(true)?.forceActiveFocus(Qt.TabFocusReason)

                    Binding {
                        target: root.controller
                        property: "searchQuery"
                        value: searchField.text
                    }
                }
            }
        }

        Repeater {
            id: modulesRepeater
            model: {
                let filteredCategories = new Array();

                for (const module of root.filteredModules) {
                    const category = filteredCategories.find((category) => category.name === module.category);
                    if (category) {
                        category.modules.push(module);
                    } else {
                        filteredCategories.push({
                            name: module.category,
                            modules: [module],
                        });
                    }
                }
                return filteredCategories;
            }

            delegate: Kirigami.FormGroup {
                id: categoryDelegate

                required property var modelData

                title: categoryDelegate.modelData.name.length === 0 ? root.controller.title : categoryDelegate.modelData.name

                Repeater {
                    model: categoryDelegate.modelData.modules

                    delegate: Kirigami.FormAction {
                        id: moduleDelegate

                        required property SettingsModule modelData

                        action: Kirigami.Action {
                            text: moduleDelegate.modelData.name
                            icon.name: moduleDelegate.modelData.icon.name
                            onTriggered: root.moduleSelected(moduleDelegate.modelData)
                        }
                    }
                }
            }
        }
    }

    Kirigami.PlaceholderMessage {
        Layout.alignment: Qt.AlignHCenter
        Layout.margins: Kirigami.Units.gridUnit
        visible: modulesRepeater.count === 0
        text: _tr.i18nc("@info:placeholder", "No matching settings")
    }
}
