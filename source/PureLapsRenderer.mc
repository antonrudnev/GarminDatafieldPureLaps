import Toybox.Graphics;
import Toybox.Lang;
import Toybox.System;
import Toybox.WatchUi;

module PureLapsRenderer {
    const BOX_PADDING as Lang.Number = 3;
    const BOX_EXTRA_SIZE as Lang.Number = BOX_PADDING * 2;
    const LABEL_BOTTOM_PADDING as Lang.Number = 4;
    const SEPARATOR_GAP as Lang.Number = 6;
    const HORIZONTAL_PADDING as Lang.Number = 4;
    const NO_SEP_GAP_RATIO as Lang.Float = 0.25;
    const NUMBER_FONT_HEIGHT_RATIO as Lang.Float = 0.64;
    const TEXT_FONT_HEIGHT_RATIO as Lang.Float = 0.76;
    const LABEL_VALUE_MAX_HEIGHT_RATIO as Lang.Float = 0.72;
    const OBSCURE_VERTICAL_RATIO as Lang.Float = 0.18;
    const OBSCURE_HORIZONTAL_RATIO as Lang.Float = 0.16;

    const VALUE_FONTS as Lang.Array < Graphics.FontType >  = [
        Graphics.FONT_NUMBER_THAI_HOT,
        Graphics.FONT_NUMBER_HOT,
        Graphics.FONT_NUMBER_MEDIUM,
        Graphics.FONT_NUMBER_MILD,
        Graphics.FONT_LARGE,
        Graphics.FONT_MEDIUM
    ];

    const LABEL_FONTS as Lang.Array < Graphics.FontType >  = [
        Graphics.FONT_SMALL,
        Graphics.FONT_TINY,
        Graphics.FONT_XTINY
    ];

    function render(
        dc as Graphics.Dc,
        backgroundColor as Graphics.ColorType,
        obscurityFlags as Lang.Number,
        config as PureLapsConfig,
        lapCounter as Lang.Number,
        workoutStepLapCounter as Lang.Number,
        workoutStepLapsLeft as Lang.Number,
        isMultiStepWorkout as Lang.Boolean) as Void {
        // 1. Resolve display mode and colors
        var displayMode = config.getDisplayMode();
        var isIntervalMode = false;
        if (displayMode == 1 && isMultiStepWorkout) {
            isIntervalMode = true;
        } else if (displayMode == 2 && isMultiStepWorkout) {
            var rotationPeriodMs = config.getRotationIntervalSec() * 1000;
            isIntervalMode = (System.getTimer() / rotationPeriodMs) % 2 == 1;
        }

        var foregroundColor = backgroundColor == Graphics.COLOR_BLACK
             ? Graphics.COLOR_WHITE
             : Graphics.COLOR_BLACK;
        var frameColor = config.getFrameColor();

        var title = isIntervalMode
             ? config.getDoneTag() + "/" + config.getLeftTag()
             : config.getDefaultTag();
        var firstText = (isIntervalMode ? workoutStepLapCounter : lapCounter).toString();
        var secondText = workoutStepLapsLeft < 0 ? "-" : workoutStepLapsLeft.toString();
        var separatorText = isIntervalMode ? config.getSeparatorTag() : "";

        // 2. Calculate content bounds with screen obscurity margins
        var width = dc.getWidth();
        var height = dc.getHeight();
        var obscuresTop = (obscurityFlags & WatchUi.DataField.OBSCURE_TOP) != 0;
        var obscuresBottom = (obscurityFlags & WatchUi.DataField.OBSCURE_BOTTOM) != 0;
        var obscuresLeft = (obscurityFlags & WatchUi.DataField.OBSCURE_LEFT) != 0;
        var obscuresRight = (obscurityFlags & WatchUi.DataField.OBSCURE_RIGHT) != 0;

        var topMargin = obscuresTop ? (height * OBSCURE_VERTICAL_RATIO).toNumber() : 0;
        var bottomMargin = obscuresBottom ? (height * OBSCURE_VERTICAL_RATIO).toNumber() : 0;
        var usableHeight = height - topMargin - bottomMargin;

        var leftMargin = 2;
        var rightMargin = 2;
        if ((obscuresTop || obscuresBottom) && !obscuresLeft && !obscuresRight) {
            leftMargin = (width * OBSCURE_HORIZONTAL_RATIO).toNumber();
            rightMargin = (width * OBSCURE_HORIZONTAL_RATIO).toNumber();
        } else {
            if (obscuresLeft) {
                leftMargin = width / 8;
            }
            if (obscuresRight) {
                rightMargin = width / 8;
            }
        }
        var contentWidth = width - leftMargin - rightMargin;
        var contentCenterX = leftMargin + contentWidth / 2;

        // 3. Select header label font and primary value font
        var effectiveLabelFont = null;
        if (!(displayMode == 2 && isMultiStepWorkout)) {
            effectiveLabelFont = resolveLabelFont(
                    dc, title, firstText, secondText, separatorText,
                    contentWidth, usableHeight, isIntervalMode);
        } else {
            var totalLabelFont = resolveLabelFont(
                    dc, config.getDefaultTag(), lapCounter.toString(), "", "",
                    contentWidth, usableHeight, false);
            var intervalLabelFont = resolveLabelFont(
                    dc, config.getDoneTag() + "/" + config.getLeftTag(),
                    workoutStepLapCounter.toString(), secondText, config.getSeparatorTag(),
                    contentWidth, usableHeight, true);
            if (totalLabelFont != null && intervalLabelFont != null) {
                effectiveLabelFont = Graphics.FONT_SMALL;
                var firstLabel = totalLabelFont as Graphics.FontType;
                var secondLabel = intervalLabelFont as Graphics.FontType;
                for (var i = 0; i < LABEL_FONTS.size(); i += 1) {
                    var candidate = LABEL_FONTS[i] as Graphics.FontType;
                    if (candidate == firstLabel || candidate == secondLabel) {
                        effectiveLabelFont = candidate;
                    }
                }
            }
        }

        var reservedLabelHeight = 0;
        if (effectiveLabelFont != null) {
            reservedLabelHeight = getEffectiveFontHeight(dc, effectiveLabelFont as Graphics.FontType)
                 + LABEL_BOTTOM_PADDING;
        }
        var valueAreaHeight = usableHeight - reservedLabelHeight;
        var firstValueWidth = isIntervalMode ? contentWidth : contentWidth - HORIZONTAL_PADDING;
        var valueFont = getDisplayValueFont(
                dc, firstText, secondText, separatorText,
                firstValueWidth, valueAreaHeight, isIntervalMode);

        // 4. Clear screen and draw header + values
        dc.setColor(backgroundColor, backgroundColor);
        dc.clear();
        dc.setColor(foregroundColor, backgroundColor);

        if (effectiveLabelFont != null) {
            dc.drawText(
                contentCenterX,
                topMargin,
                effectiveLabelFont as Graphics.FontType,
                title,
                Graphics.TEXT_JUSTIFY_CENTER);
        }

        var valueCenterY = topMargin + reservedLabelHeight + valueAreaHeight / 2;
        var style = {
            :font => valueFont,
            :frameColor => frameColor,
            :textColor => foregroundColor
        } as Lang.Dictionary<Lang.Symbol, Lang.Object>;

        if (isIntervalMode) {
            drawIntervalValues(dc, firstText, separatorText, secondText, contentCenterX, valueCenterY, style);
        } else {
            var textWidth = dc.getTextWidthInPixels(firstText, valueFont);
            drawLapValue(dc, firstText, textWidth, contentCenterX, valueCenterY, false, style);
        }
    }

    function resolveLabelFont(
        dc as Graphics.Dc,
        title as Lang.String,
        firstText as Lang.String,
        secondText as Lang.String,
        separatorText as Lang.String,
        contentWidth as Lang.Number,
        usableHeight as Lang.Number,
        isIntervalMode as Lang.Boolean) as Graphics.FontType ? {
        var firstValueWidth = isIntervalMode ? contentWidth : contentWidth - HORIZONTAL_PADDING;
        var minLabelHeight = getEffectiveFontHeight(dc, Graphics.FONT_XTINY) + LABEL_BOTTOM_PADDING;
        var targetValueFont = getDisplayValueFont(
                dc, firstText, secondText, separatorText,
                firstValueWidth, usableHeight - minLabelHeight, isIntervalMode);
        if (targetValueFont == Graphics.FONT_MEDIUM) {
            return null;
        }

        var targetValueHeight = getEffectiveFontHeight(dc, targetValueFont);
        for (var i = 0; i < LABEL_FONTS.size(); i += 1) {
            var candidateLabel = LABEL_FONTS[i] as Graphics.FontType;
            if (dc.getTextWidthInPixels(title, candidateLabel) > contentWidth - HORIZONTAL_PADDING) {
                continue;
            }
            if (targetValueFont == Graphics.FONT_LARGE && candidateLabel != Graphics.FONT_XTINY) {
                continue;
            }

            var labelEffectiveHeight = getEffectiveFontHeight(dc, candidateLabel);
            if (labelEffectiveHeight > (targetValueHeight * LABEL_VALUE_MAX_HEIGHT_RATIO).toNumber()) {
                continue;
            }

            var candidateValueFont = getDisplayValueFont(
                    dc, firstText, secondText, separatorText,
                    firstValueWidth, usableHeight - (labelEffectiveHeight + LABEL_BOTTOM_PADDING), isIntervalMode);
            if (candidateValueFont == targetValueFont) {
                return candidateLabel;
            }
        }
        return null;
    }

    function getDisplayValueFont(
        dc as Graphics.Dc,
        firstText as Lang.String,
        secondText as Lang.String,
        separatorText as Lang.String,
        maxWidth as Lang.Number,
        maxHeight as Lang.Number,
        isIntervalMode as Lang.Boolean) as Graphics.FontType {
        for (var i = 0; i < VALUE_FONTS.size(); i += 1) {
            var candidateFont = VALUE_FONTS[i] as Graphics.FontType;
            if (!isIntervalMode) {
                if (dc.getTextWidthInPixels(firstText, candidateFont) + HORIZONTAL_PADDING <= maxWidth
                     && getEffectiveFontHeight(dc, candidateFont) <= maxHeight) {
                    return candidateFont;
                }
                continue;
            }

            var valueHeight = getEffectiveFontHeight(dc, candidateFont) + BOX_EXTRA_SIZE;
            var doneWidth = dc.getTextWidthInPixels(firstText, candidateFont);
            var leftWidth = dc.getTextWidthInPixels(secondText, candidateFont);
            var zeroWidth = dc.getTextWidthInPixels("0", candidateFont);
            leftWidth = leftWidth < zeroWidth ? zeroWidth : leftWidth;

            var separatorHeight = 0;
            var middleWidth = 0;
            if (separatorText.length() > 0) {
                var separatorFont = getSeparatorFont(candidateFont);
                separatorHeight = getEffectiveFontHeight(dc, separatorFont);
                middleWidth = SEPARATOR_GAP
                     + dc.getTextWidthInPixels(separatorText, separatorFont)
                     + SEPARATOR_GAP;
            } else {
                var dynamicGap = (dc.getFontHeight(candidateFont) * NO_SEP_GAP_RATIO).toNumber();
                middleWidth = dynamicGap < SEPARATOR_GAP ? SEPARATOR_GAP : dynamicGap;
            }
            var totalWidth = doneWidth + middleWidth + leftWidth + BOX_EXTRA_SIZE;
            if (totalWidth + HORIZONTAL_PADDING <= maxWidth
                 && valueHeight <= maxHeight
                 && separatorHeight <= maxHeight) {
                return candidateFont;
            }
        }
        return Graphics.FONT_MEDIUM;
    }
    function getEffectiveFontHeight(dc as Graphics.Dc, font as Graphics.FontType) as Lang.Number {
        var fontHeight = dc.getFontHeight(font);
        if (font == Graphics.FONT_NUMBER_THAI_HOT
             || font == Graphics.FONT_NUMBER_HOT
             || font == Graphics.FONT_NUMBER_MEDIUM
             || font == Graphics.FONT_NUMBER_MILD) {
            return (fontHeight * NUMBER_FONT_HEIGHT_RATIO).toNumber();
        }
        return (fontHeight * TEXT_FONT_HEIGHT_RATIO).toNumber();
    }
    function getSeparatorFont(font as Graphics.FontType) as Graphics.FontType {
        if (font == Graphics.FONT_NUMBER_THAI_HOT || font == Graphics.FONT_NUMBER_HOT) {
            return Graphics.FONT_LARGE;
        }
        if (font == Graphics.FONT_NUMBER_MEDIUM || font == Graphics.FONT_LARGE) {
            return Graphics.FONT_MEDIUM;
        }
        return Graphics.FONT_SMALL;
    }
    function drawIntervalValues(
        dc as Graphics.Dc,
        doneText as Lang.String,
        separatorText as Lang.String,
        leftText as Lang.String,
        centerX as Lang.Number,
        centerY as Lang.Number,
        style as Lang.Dictionary<Lang.Symbol, Lang.Object>) as Void {
        var valueFont = style[:font] as Graphics.FontType;
        var textColor = style[:textColor] as Graphics.ColorType;
        var doneWidth = dc.getTextWidthInPixels(doneText, valueFont);
        var leftWidth = dc.getTextWidthInPixels(leftText, valueFont);
        var zeroWidth = dc.getTextWidthInPixels("0", valueFont);
        leftWidth = leftWidth < zeroWidth ? zeroWidth : leftWidth;
        var frameWidth = leftWidth + BOX_EXTRA_SIZE;
        var hasSeparator = separatorText.length() > 0;
        var separatorFont = valueFont;
        var separatorWidth = 0;
        var middleWidth = 0;
        if (hasSeparator) {
            separatorFont = getSeparatorFont(valueFont);
            separatorWidth = dc.getTextWidthInPixels(separatorText, separatorFont);
            middleWidth = SEPARATOR_GAP + separatorWidth + SEPARATOR_GAP;
        } else {
            var dynamicGap = (dc.getFontHeight(valueFont) * NO_SEP_GAP_RATIO).toNumber();
            middleWidth = dynamicGap < SEPARATOR_GAP ? SEPARATOR_GAP : dynamicGap;
        }
        var totalWidth = doneWidth + middleWidth + frameWidth;
        var groupLeft = centerX - totalWidth / 2;
        var doneCenterX = groupLeft + doneWidth / 2;
        var leftCenterX = groupLeft + doneWidth + middleWidth + frameWidth / 2;
        drawLapValue(dc, doneText, doneWidth, doneCenterX, centerY, false, style);
        if (hasSeparator) {
            var separatorCenterX = groupLeft + doneWidth + SEPARATOR_GAP + separatorWidth / 2;
            dc.setColor(textColor, Graphics.COLOR_TRANSPARENT);
            dc.drawText(
                separatorCenterX,
                centerY,
                separatorFont,
                separatorText,
                Graphics.TEXT_JUSTIFY_CENTER | Graphics.TEXT_JUSTIFY_VCENTER);
        }
        drawLapValue(dc, leftText, leftWidth, leftCenterX, centerY, true, style);
    }
    function drawLapValue(
        dc as Graphics.Dc,
        text as Lang.String,
        textWidth as Lang.Number,
        centerX as Lang.Number,
        centerY as Lang.Number,
        boxed as Lang.Boolean,
        style as Lang.Dictionary<Lang.Symbol, Lang.Object>) as Void {
        var font = style[:font] as Graphics.FontType;
        var textColor = style[:textColor] as Graphics.ColorType;
        if (boxed) {
            var frameColor = style[:frameColor] as Graphics.ColorType;
            var textHeight = getEffectiveFontHeight(dc, font);
            dc.setColor(frameColor, Graphics.COLOR_TRANSPARENT);
            dc.setPenWidth(2);
            dc.drawRectangle(
                centerX - textWidth / 2 - BOX_PADDING,
                centerY - textHeight / 2 - BOX_PADDING,
                textWidth + BOX_EXTRA_SIZE,
                textHeight + BOX_EXTRA_SIZE);
        }
        dc.setColor(textColor, Graphics.COLOR_TRANSPARENT);
        dc.drawText(
            centerX,
            centerY,
            font,
            text,
            Graphics.TEXT_JUSTIFY_CENTER | Graphics.TEXT_JUSTIFY_VCENTER);
    }
}