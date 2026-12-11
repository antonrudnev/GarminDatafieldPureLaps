import Toybox.Graphics;
import Toybox.Lang;
import Toybox.System;
import Toybox.WatchUi;

module PureLapsRenderer {
    const BOX_PADDING as Lang.Number = 3;
    const BOX_EXTRA_SIZE as Lang.Number = BOX_PADDING * 2;
    const LABEL_BOTTOM_PADDING as Lang.Number = 4;
    const NUMBER_FONT_HEIGHT_RATIO as Lang.Float = 0.64;
    const LABEL_VALUE_MAX_HEIGHT_RATIO as Lang.Float = 0.72;
    const OBSCURE_VERTICAL_RATIO as Lang.Float = 0.18;
    const OBSCURE_HORIZONTAL_RATIO as Lang.Float = 0.16;
    const VALUE_FONTS as Lang.Array<Graphics.FontType> = [
        Graphics.FONT_NUMBER_THAI_HOT,
        Graphics.FONT_NUMBER_HOT,
        Graphics.FONT_NUMBER_MEDIUM,
        Graphics.FONT_NUMBER_MILD,
        Graphics.FONT_LARGE,
        Graphics.FONT_MEDIUM
    ];
    const LABEL_FONTS as Lang.Array<Graphics.FontType> = [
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
        isMultiStepWorkout as Lang.Boolean
    ) as Void {
        var width = dc.getWidth();
        var height = dc.getHeight();
        var foregroundColor = backgroundColor == Graphics.COLOR_BLACK
            ? Graphics.COLOR_WHITE
            : Graphics.COLOR_BLACK;
        var obscuresTop = (obscurityFlags & WatchUi.DataField.OBSCURE_TOP) != 0;
        var obscuresBottom = (obscurityFlags & WatchUi.DataField.OBSCURE_BOTTOM) != 0;
        var obscuresLeft = (obscurityFlags & WatchUi.DataField.OBSCURE_LEFT) != 0;
        var obscuresRight = (obscurityFlags & WatchUi.DataField.OBSCURE_RIGHT) != 0;
        var isWorkoutInterval = false;
        var displayMode = config.getDisplayMode();
        if (displayMode == 1 && isMultiStepWorkout) {
            isWorkoutInterval = true;
        } else if (displayMode == 2 && isMultiStepWorkout) {
            var rotationPeriodMs = config.getRotationIntervalSec() * 1000;
            isWorkoutInterval = (System.getTimer() / rotationPeriodMs) % 2 == 1;
        }
        var frameColor = config.getFrameColor();
        var title = config.getDefaultTag();

        if (isWorkoutInterval) {
            title = config.getDoneTag() + "/" + config.getLeftTag();
        }

        var topMargin = 0;
        var bottomMargin = 0;
        if (obscuresTop) {
            topMargin = (height * OBSCURE_VERTICAL_RATIO).toNumber();
        }
        if (obscuresBottom) {
            bottomMargin = (height * OBSCURE_VERTICAL_RATIO).toNumber();
        }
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

        dc.setColor(backgroundColor, backgroundColor);
        dc.clear();
        dc.setColor(foregroundColor, backgroundColor);

        var intervalLayout = isWorkoutInterval;
        var firstValue = intervalLayout ? workoutStepLapCounter : lapCounter;
        var secondValue = workoutStepLapsLeft;
        var firstText = firstValue.toString();
        var secondText = secondValue < 0 ? "-" : secondValue.toString();
        var separatorText = intervalLayout ? config.getSeparatorTag() : "";
        var firstValueWidth = intervalLayout
            ? contentWidth
            : contentWidth - 4;
        var effectiveLabelFont = null;
        if (!(displayMode == 2 && isMultiStepWorkout)) {
            effectiveLabelFont = resolveLabelFont(
                dc,
                title,
                firstText,
                secondText,
                separatorText,
                contentWidth,
                usableHeight,
                intervalLayout
            );
        } else {
            var totalLabelFont = resolveLabelFont(
                dc,
                config.getDefaultTag(),
                lapCounter.toString(),
                "",
                "",
                contentWidth,
                usableHeight,
                false
            );
            var intervalLabelFont = resolveLabelFont(
                dc,
                config.getDoneTag() + "/" + config.getLeftTag(),
                workoutStepLapCounter.toString(),
                secondText,
                config.getSeparatorTag(),
                contentWidth,
                usableHeight,
                true
            );
            if (totalLabelFont != null && intervalLabelFont != null) {
                effectiveLabelFont = Graphics.FONT_SMALL;
                var smallerFirstFont = totalLabelFont as Graphics.FontType;
                var smallerOtherFont = intervalLabelFont as Graphics.FontType;
                for (var i = 0; i < LABEL_FONTS.size(); i += 1) {
                    var candidateLabel = LABEL_FONTS[i] as Graphics.FontType;
                    if (candidateLabel == smallerFirstFont
                            || candidateLabel == smallerOtherFont) {
                        effectiveLabelFont = candidateLabel;
                    }
                }
            }
        }

        var showLabel = effectiveLabelFont != null;
        var labelFont = Graphics.FONT_XTINY;
        var reservedLabelHeight = 0;
        if (showLabel) {
            labelFont = effectiveLabelFont as Graphics.FontType;
            reservedLabelHeight = getEffectiveFontHeight(dc, labelFont)
                + LABEL_BOTTOM_PADDING;
        }
        var valueAreaTop = topMargin + reservedLabelHeight;
        var valueAreaHeight = usableHeight - reservedLabelHeight;
        var firstFont = getDisplayValueFont(
            dc,
            firstText,
            secondText,
            separatorText,
            firstValueWidth,
            valueAreaHeight,
            intervalLayout
        );

        if (showLabel) {
            dc.drawText(
                contentCenterX,
                topMargin,
                labelFont,
                title,
                Graphics.TEXT_JUSTIFY_CENTER
            );
        }
        var valueCenterY = valueAreaTop + valueAreaHeight / 2;

        if (intervalLayout) {
            drawIntervalValues(
                dc,
                firstText,
                config.getSeparatorTag(),
                secondText,
                contentCenterX,
                valueCenterY,
                firstFont,
                frameColor,
                foregroundColor
            );
        } else {
            drawLapValue(
                dc,
                firstText,
                dc.getTextWidthInPixels(firstText, firstFont),
                contentCenterX,
                valueCenterY,
                firstFont,
                false,
                frameColor,
                foregroundColor
            );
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
        intervalLayout as Lang.Boolean
    ) as Graphics.FontType? {
        var labelCandidates = LABEL_FONTS;
        var firstValueWidth = intervalLayout
            ? contentWidth
            : contentWidth - 4;
        var minLabelHeight = getEffectiveFontHeight(dc, Graphics.FONT_XTINY)
            + LABEL_BOTTOM_PADDING;
        var targetValueFont = getDisplayValueFont(
            dc,
            firstText,
            secondText,
            separatorText,
            firstValueWidth,
            usableHeight - minLabelHeight,
            intervalLayout
        );
        if (targetValueFont == Graphics.FONT_MEDIUM) {
            return null;
        }
        var targetValueHeight = getEffectiveFontHeight(dc, targetValueFont);
        for (var i = 0; i < labelCandidates.size(); i += 1) {
            var candidateLabel = labelCandidates[i] as Graphics.FontType;
            if (dc.getTextWidthInPixels(title, candidateLabel) > contentWidth - 4) {
                continue;
            }
            if (targetValueFont == Graphics.FONT_LARGE
                    && candidateLabel != Graphics.FONT_XTINY) {
                continue;
            }
            var labelEffectiveHeight = getEffectiveFontHeight(dc, candidateLabel);
            if (labelEffectiveHeight
                    > (targetValueHeight * LABEL_VALUE_MAX_HEIGHT_RATIO).toNumber()) {
                continue;
            }
            var candidateValueFont = getDisplayValueFont(
                dc,
                firstText,
                secondText,
                separatorText,
                firstValueWidth,
                usableHeight - (labelEffectiveHeight + LABEL_BOTTOM_PADDING),
                intervalLayout
            );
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
        intervalLayout as Lang.Boolean
    ) as Graphics.FontType {
        if (intervalLayout) {
            for (var i = 0; i < VALUE_FONTS.size(); i += 1) {
                var candidateFont = VALUE_FONTS[i] as Graphics.FontType;
                var valueHeight = getEffectiveFontHeight(dc, candidateFont)
                    + BOX_EXTRA_SIZE;
                var doneWidth = dc.getTextWidthInPixels(firstText, candidateFont);
                var leftWidth = dc.getTextWidthInPixels(secondText, candidateFont);
                var zeroWidth = dc.getTextWidthInPixels("0", candidateFont);
                if (leftWidth < zeroWidth) {
                    leftWidth = zeroWidth;
                }
                var separatorHeight = 0;
                var totalWidth = 0;
                if (separatorText.length() > 0) {
                    var separatorFont = getSeparatorFont(candidateFont);
                    separatorHeight = getEffectiveFontHeight(dc, separatorFont);
                    var separatorWidth = dc.getTextWidthInPixels(
                        separatorText,
                        separatorFont
                    );
                    totalWidth = doneWidth + 6 + separatorWidth + 6
                        + leftWidth + BOX_EXTRA_SIZE;
                } else {
                    var gap = (dc.getFontHeight(candidateFont) * 0.25).toNumber();
                    if (gap < 6) {
                        gap = 6;
                    }
                    totalWidth = doneWidth + gap + leftWidth + BOX_EXTRA_SIZE;
                }
                if (totalWidth + 4 <= maxWidth
                        && valueHeight <= maxHeight
                        && separatorHeight <= maxHeight) {
                    return candidateFont;
                }
            }
            return Graphics.FONT_MEDIUM;
        }

        for (var i = 0; i < VALUE_FONTS.size(); i += 1) {
            var candidateFont = VALUE_FONTS[i] as Graphics.FontType;
            if (dc.getTextWidthInPixels(firstText, candidateFont)
                        + 4 <= maxWidth
                    && getEffectiveFontHeight(dc, candidateFont) <= maxHeight) {
                return candidateFont;
            }
        }
        return Graphics.FONT_MEDIUM;
    }

    function getEffectiveFontHeight(
        dc as Graphics.Dc,
        font as Graphics.FontType
    ) as Lang.Number {
        var fontHeight = dc.getFontHeight(font);
        if (font == Graphics.FONT_NUMBER_THAI_HOT
                || font == Graphics.FONT_NUMBER_HOT
                || font == Graphics.FONT_NUMBER_MEDIUM
                || font == Graphics.FONT_NUMBER_MILD) {
            return (fontHeight * NUMBER_FONT_HEIGHT_RATIO).toNumber();
        }
        return (fontHeight * 0.76).toNumber();
    }

    function getSeparatorFont(font as Graphics.FontType) as Graphics.FontType {
        if (font == Graphics.FONT_NUMBER_THAI_HOT
                || font == Graphics.FONT_NUMBER_HOT) {
            return Graphics.FONT_LARGE;
        }
        if (font == Graphics.FONT_NUMBER_MEDIUM
                || font == Graphics.FONT_LARGE) {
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
        valueFont as Graphics.FontType,
        frameColor as Graphics.ColorType,
        textColor as Graphics.ColorType
    ) as Void {
        var doneWidth = dc.getTextWidthInPixels(doneText, valueFont);
        var leftWidth = dc.getTextWidthInPixels(leftText, valueFont);
        var zeroWidth = dc.getTextWidthInPixels("0", valueFont);
        if (leftWidth < zeroWidth) {
            leftWidth = zeroWidth;
        }
        var frameWidth = leftWidth + BOX_EXTRA_SIZE;
        var hasSeparator = separatorText.length() > 0;
        var gap = 6;
        var separatorFont = valueFont;
        var separatorWidth = 0;
        var middleWidth = 0;
        if (hasSeparator) {
            separatorFont = getSeparatorFont(valueFont);
            separatorWidth = dc.getTextWidthInPixels(separatorText, separatorFont);
            middleWidth = gap + separatorWidth + gap;
        } else {
            middleWidth = (dc.getFontHeight(valueFont) * 0.25).toNumber();
            if (middleWidth < 6) {
                middleWidth = 6;
            }
        }
        var totalWidth = doneWidth + middleWidth + frameWidth;
        var groupLeft = centerX - totalWidth / 2;
        var doneCenterX = groupLeft + doneWidth / 2;
        var leftCenterX = groupLeft + doneWidth + middleWidth + frameWidth / 2;

        drawLapValue(
            dc,
            doneText,
            doneWidth,
            doneCenterX,
            centerY,
            valueFont,
            false,
            frameColor,
            textColor
        );
        if (hasSeparator) {
            var separatorCenterX = groupLeft + doneWidth + gap + separatorWidth / 2;
            dc.setColor(textColor, Graphics.COLOR_TRANSPARENT);
            dc.drawText(
                separatorCenterX,
                centerY,
                separatorFont,
                separatorText,
                Graphics.TEXT_JUSTIFY_CENTER | Graphics.TEXT_JUSTIFY_VCENTER
            );
        }
        drawLapValue(
            dc,
            leftText,
            leftWidth,
            leftCenterX,
            centerY,
            valueFont,
            true,
            frameColor,
            textColor
        );
    }

    function drawLapValue(
        dc as Graphics.Dc,
        text as Lang.String,
        textWidth as Lang.Number,
        centerX as Lang.Number,
        centerY as Lang.Number,
        font as Graphics.FontType,
        boxed as Lang.Boolean,
        frameColor as Graphics.ColorType,
        textColor as Graphics.ColorType
    ) as Void {
        if (boxed) {
            var textHeight = getEffectiveFontHeight(dc, font);
            dc.setColor(frameColor, Graphics.COLOR_TRANSPARENT);
            dc.setPenWidth(2);
            dc.drawRectangle(
                centerX - textWidth / 2 - BOX_PADDING,
                centerY - textHeight / 2 - BOX_PADDING,
                textWidth + BOX_EXTRA_SIZE,
                textHeight + BOX_EXTRA_SIZE
            );
        }

        dc.setColor(textColor, Graphics.COLOR_TRANSPARENT);
        dc.drawText(
            centerX,
            centerY,
            font,
            text,
            Graphics.TEXT_JUSTIFY_CENTER | Graphics.TEXT_JUSTIFY_VCENTER
        );
    }
}
