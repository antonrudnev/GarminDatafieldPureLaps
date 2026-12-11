import Toybox.Graphics;
import Toybox.Lang;
import Toybox.Math;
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

    function computeLayout(
        dc as Graphics.Dc,
        obscurityFlags as Lang.Number,
        config as PureLapsConfig
    ) as Lang.Dictionary<Lang.Symbol, Lang.Object> {
        var width = dc.getWidth();
        var height = dc.getHeight();
        var obscuresTop = (obscurityFlags & WatchUi.DataField.OBSCURE_TOP) != 0;
        var obscuresBottom = (obscurityFlags & WatchUi.DataField.OBSCURE_BOTTOM) != 0;
        var obscuresLeft = (obscurityFlags & WatchUi.DataField.OBSCURE_LEFT) != 0;
        var obscuresRight = (obscurityFlags & WatchUi.DataField.OBSCURE_RIGHT) != 0;
        var topMargin = obscuresTop
            ? (height * OBSCURE_VERTICAL_RATIO).toNumber()
            : 0;
        var bottomMargin = obscuresBottom
            ? (height * OBSCURE_VERTICAL_RATIO).toNumber()
            : 0;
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
        var separatorText = config.getSeparatorTag();
        var doneLeftTag = config.getDoneTag() + "/" + config.getLeftTag();

        var totalLabelFont = resolveLabelFont(
            dc,
            config.getDefaultTag(),
            "00",
            "",
            "",
            contentWidth,
            usableHeight,
            false
        );
        var intervalLabelFont = resolveLabelFont(
            dc,
            doneLeftTag,
            "00",
            "00",
            separatorText,
            contentWidth,
            usableHeight,
            true
        );
        if (config.getDisplayMode() == 2
                && totalLabelFont != null
                && intervalLabelFont != null) {
            var smallerFont = Graphics.FONT_SMALL;
            var firstLabel = totalLabelFont as Graphics.FontType;
            var secondLabel = intervalLabelFont as Graphics.FontType;
            for (var i = 0; i < LABEL_FONTS.size(); i += 1) {
                var candidate = LABEL_FONTS[i] as Graphics.FontType;
                if (candidate == firstLabel || candidate == secondLabel) {
                    smallerFont = candidate;
                }
            }
            totalLabelFont = smallerFont;
            intervalLabelFont = smallerFont;
        }

        var totalReservedLabelHeight = totalLabelFont == null
            ? 0
            : getEffectiveFontHeight(dc, totalLabelFont as Graphics.FontType)
                + LABEL_BOTTOM_PADDING;
        var totalValueHeight = usableHeight - totalReservedLabelHeight;
        var totalValueFont = getDisplayValueFont(
            dc,
            "00",
            "",
            "",
            contentWidth - HORIZONTAL_PADDING,
            totalValueHeight,
            false
        );
        var totalValueCenterY = topMargin + totalReservedLabelHeight
            + (totalValueHeight / 2);
        var totalLayout = {
            :labelFont => totalLabelFont,
            :valueFont => totalValueFont,
            :valueCenterY => totalValueCenterY
        } as Lang.Dictionary<Lang.Symbol, Lang.Object>;

        var intervalReservedLabelHeight = intervalLabelFont == null
            ? 0
            : getEffectiveFontHeight(dc, intervalLabelFont as Graphics.FontType)
                + LABEL_BOTTOM_PADDING;
        var intervalValueHeight = usableHeight - intervalReservedLabelHeight;
        var intervalValueFont = getDisplayValueFont(
            dc,
            "00",
            "00",
            separatorText,
            contentWidth,
            intervalValueHeight,
            true
        );
        var intervalValueCenterY = topMargin + intervalReservedLabelHeight
            + (intervalValueHeight / 2);
        var boxTextWidth = dc.getTextWidthInPixels("00", intervalValueFont);
        var boxHeight = getEffectiveFontHeight(dc, intervalValueFont)
            + BOX_EXTRA_SIZE;
        var separatorFont = intervalValueFont;
        var separatorWidth = 0;
        var middleWidth = 0;
        if (separatorText.length() > 0) {
            separatorFont = getSeparatorFont(intervalValueFont);
            separatorWidth = dc.getTextWidthInPixels(separatorText, separatorFont);
            middleWidth = SEPARATOR_GAP + separatorWidth + SEPARATOR_GAP;
        } else {
            var dynamicGap = (dc.getFontHeight(intervalValueFont) * NO_SEP_GAP_RATIO).toNumber();
            middleWidth = dynamicGap < SEPARATOR_GAP ? SEPARATOR_GAP : dynamicGap;
        }
        var intervalLayout = {
            :labelFont => intervalLabelFont,
            :valueFont => intervalValueFont,
            :valueCenterY => intervalValueCenterY,
            :boxTextWidth => boxTextWidth,
            :boxHeight => boxHeight,
            :separatorFont => separatorFont,
            :separatorWidth => separatorWidth,
            :middleWidth => middleWidth
        } as Lang.Dictionary<Lang.Symbol, Lang.Object>;

        return {
            :topMargin => topMargin,
            :contentCenterX => contentCenterX,
            :totalLayout => totalLayout,
            :intervalLayout => intervalLayout,
            :frameColor => config.getFrameColor(),
            :defaultTag => config.getDefaultTag(),
            :doneLeftTag => doneLeftTag,
            :separatorText => separatorText
        } as Lang.Dictionary<Lang.Symbol, Lang.Object>;
    }

    function render(
        dc as Graphics.Dc,
        backgroundColor as Graphics.ColorType,
        config as PureLapsConfig,
        lapCounter as Lang.Number,
        workoutStepLapCounter as Lang.Number,
        workoutStepLapsLeft as Lang.Float,
        isMultiStepWorkout as Lang.Boolean,
        layoutState as Lang.Dictionary<Lang.Symbol, Lang.Object>) as Void {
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
        var frameColor = layoutState[:frameColor] as Graphics.ColorType;
        var title = isIntervalMode
             ? layoutState[:doneLeftTag] as Lang.String
             : layoutState[:defaultTag] as Lang.String;
        var firstText = (isIntervalMode ? workoutStepLapCounter : lapCounter).toString();
        var secondText = "-";
        if (workoutStepLapsLeft == 0.0 || workoutStepLapsLeft >= 1.0) {
            secondText = workoutStepLapsLeft.toNumber().toString();
        } else if (workoutStepLapsLeft > 0.0) {
            secondText = "." + Math.round(workoutStepLapsLeft * 10.0).toNumber().toString();
        }
        var separatorText = isIntervalMode
            ? layoutState[:separatorText] as Lang.String
            : "";
        var topMargin = layoutState[:topMargin] as Lang.Number;
        var contentCenterX = layoutState[:contentCenterX] as Lang.Number;
        var modeLayout = layoutState[:totalLayout] as Lang.Dictionary<Lang.Symbol, Lang.Object>;
        if (isIntervalMode) {
            modeLayout = layoutState[:intervalLayout] as Lang.Dictionary<Lang.Symbol, Lang.Object>;
        }
        var effectiveLabelFont = modeLayout[:labelFont];
        var valueFont = modeLayout[:valueFont] as Graphics.FontType;
        var valueCenterY = modeLayout[:valueCenterY] as Lang.Number;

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
        if (isIntervalMode) {
            var intervalStyle = {
                :font => valueFont,
                :frameColor => frameColor,
                :textColor => foregroundColor,
                :boxHeight => modeLayout[:boxHeight],
                :separatorFont => modeLayout[:separatorFont]
            } as Lang.Dictionary<Lang.Symbol, Lang.Object>;
            drawIntervalValues(
                dc,
                firstText,
                separatorText,
                secondText,
                contentCenterX,
                valueCenterY,
                intervalStyle,
                modeLayout
            );
        } else {
            var totalStyle = {
                :font => valueFont,
                :frameColor => frameColor,
                :textColor => foregroundColor
            } as Lang.Dictionary<Lang.Symbol, Lang.Object>;
            var textWidth = dc.getTextWidthInPixels(firstText, valueFont);
            drawLapValue(dc, firstText, textWidth, contentCenterX, valueCenterY, false, totalStyle);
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
        style as Lang.Dictionary<Lang.Symbol, Lang.Object>,
        intervalLayout as Lang.Dictionary<Lang.Symbol, Lang.Object>) as Void {
        var valueFont = style[:font] as Graphics.FontType;
        var textColor = style[:textColor] as Graphics.ColorType;
        var doneWidth = dc.getTextWidthInPixels(doneText, valueFont);
        var leftWidth = intervalLayout[:boxTextWidth] as Lang.Number;
        var frameWidth = leftWidth + BOX_EXTRA_SIZE;
        var hasSeparator = separatorText.length() > 0;
        var separatorFont = intervalLayout[:separatorFont] as Graphics.FontType;
        var separatorWidth = intervalLayout[:separatorWidth] as Lang.Number;
        var middleWidth = intervalLayout[:middleWidth] as Lang.Number;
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
            var textFont = font;
            if (text.equals("-") && style.hasKey(:separatorFont)) {
                textFont = style[:separatorFont] as Graphics.FontType;
            }
        if (boxed) {
            var frameColor = style[:frameColor] as Graphics.ColorType;
            var textHeight = style[:boxHeight] as Lang.Number
                - BOX_EXTRA_SIZE;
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
            textFont,
            text,
            Graphics.TEXT_JUSTIFY_CENTER | Graphics.TEXT_JUSTIFY_VCENTER);
    }
}