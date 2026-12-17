// SPDX-FileCopyrightText: 2020 Tobias Fella <fella@posteo.de>
// SPDX-FileCopyrightText: 2021 Carl Schwan <carl@carlschwan.eu>
// SPDX-FileCopyrightText: 2021 Felipe Kinoshita <kinofhek@gmail.com>
// SPDX-FileCopyrightText: 2021 Marco Martin <mart@kde.org>
// SPDX-License-Identifier: LGPL-2.0-or-later

pragma ComponentBehavior: Bound

import QtQuick
import QtQuick.Controls as QQC
import QtQuick.Layouts
import org.kde.ki18n
import org.kde.kirigami as Kirigami
import org.kde.kirigami.settings

ListView {
    id: root
    width: parent.width
    height: parent.height
    interactive: false

    signal moduleSelected(SettingsModule module)

    required property QtObject controller
    required property list<SettingsModule> filteredModules
    required property SettingsModule currentModule

    function focusResult(index: int): void {
        if (index < 0) {
            root.controller.focusSearch();
        } else if (index < root.count) {
            const item = root.itemAtIndex(index);
            if (item) {
                item.forceActiveFocus(Qt.TabFocusReason);
            }
        }
    }

    KI18nContext {
        id: _tr
        translationDomain: "kirigami-app-components"
    }

    currentIndex: root.filteredModules.indexOf(root.currentModule)

    model: root.filteredModules
    delegate: QQC.ItemDelegate {
        id: settingDelegate
        width: root.width

        required property int index
        required property SettingsModule modelData

        text: modelData?.name
        icon.name: modelData?.icon.name
        icon.source: modelData?.icon.source
        checked: root.currentModule === settingDelegate.modelData
        highlighted: checked

        Keys.onUpPressed: root.focusResult(index - 1)
        Keys.onDownPressed: root.focusResult(index + 1)
        Keys.onReturnPressed: clicked()
        Keys.onEnterPressed: clicked()

        onClicked: root.moduleSelected(modelData)
    }


    Kirigami.PlaceholderMessage {
        anchors.centerIn: root
        width: root.width - Kirigami.Units.gridUnit * 2
        visible: root.filteredModules.length === 0
        text: _tr.i18nc("@info:placeholder", "No matching settings")
    }
}

