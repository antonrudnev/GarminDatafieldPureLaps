import Toybox.Activity;
import Toybox.Graphics;
import Toybox.Lang;
import Toybox.Math;
import Toybox.Position;
import Toybox.System;
import Toybox.WatchUi;

class PureLapsDataFieldView extends WatchUi.DataField {
    hidden var markLocation as Position.Location? = null;
    hidden var distanceAtMark as Lang.Float = 0.0;
    hidden var timeAtMark as Lang.Number = 0;
    hidden var lapCounter as Lang.Number = 0;
    hidden var lastLapTime as Lang.Number = 0;
    hidden var workoutPrevStepCompleteTime as Lang.Number = 0;
    hidden var workoutStepDurationTime as Lang.Float = 0.0;
    hidden var workoutStepLapCounter as Lang.Number = 0;
    hidden var workoutStepLapsLeft as Lang.Number = 0;
    hidden var isMultiStepWorkout as Lang.Boolean = false;
    hidden var completedWorkoutSteps as Lang.Number = 0;

    function initialize() {
        DataField.initialize();
    }

    function compute(info as Activity.Info) as Void {
        var config = getApp().getConfig();
        var currentLocation = info.currentLocation;
        var timerTime = info.timerTime;
        var elapsedDistance = info.elapsedDistance;
        var accuracy = info.currentLocationAccuracy;

        try {
            var currentStepInfo = Activity.getCurrentWorkoutStep();
            if (currentStepInfo != null) {
                var hasInterval = currentStepInfo.step
                    instanceof Activity.WorkoutIntervalStep;
                isMultiStepWorkout = hasInterval || completedWorkoutSteps > 0;

                var nextStepInfo = Activity.getNextWorkoutStep();
                var hasNextStep = nextStepInfo != null
                    && nextStepInfo != currentStepInfo;
                isMultiStepWorkout = hasInterval
                    || hasNextStep
                    || completedWorkoutSteps > 0;
            } else {
                isMultiStepWorkout = false;
            }
        } catch (ex instanceof Lang.OperationNotAllowedException) {
            isMultiStepWorkout = isMultiStepWorkout || completedWorkoutSteps > 0;
        }

        if (elapsedDistance != null && currentLocation != null && timerTime != null
                && accuracy != null) {
            var elapsed = elapsedDistance as Lang.Float;
            var timer = timerTime as Lang.Number;
            var locationAccuracy = accuracy as Lang.Number;
            if (locationAccuracy >= Position.QUALITY_POOR
                    && markLocation == null) {
                markLocation = currentLocation;
                distanceAtMark = elapsed;
                timeAtMark = timer;
            } else if (locationAccuracy >= Position.QUALITY_POOR
                    && markLocation != null
                    && elapsed - distanceAtMark >= config.getMinLapDistance()) {
                var mark = markLocation as Position.Location;
                try {
                    var workoutStepInfo = Activity.getCurrentWorkoutStep();
                    if (workoutStepInfo != null) {
                        var workoutStep = workoutStepInfo.step;
                        if (workoutStep instanceof Activity.WorkoutIntervalStep) {
                            workoutStep = workoutStep.activeStep;
                        }
                        if (workoutStep.durationType == Activity.WORKOUT_STEP_DURATION_TIME
                                && workoutStep.durationValue != null) {
                            workoutStepDurationTime = workoutStep.durationValue.toFloat();
                        }
                    }
                } catch (ex instanceof Lang.OperationNotAllowedException) {
                }
                if (distanceBetween(mark, currentLocation) <= config.getMarkAccuracy()) {
                    lapCounter += 1;
                    distanceAtMark = elapsed;
                    lastLapTime = (((timer - timeAtMark).toFloat()) / 1000.0).toNumber();
                    timeAtMark = timer;

                    if (workoutStepDurationTime > 0) {
                        workoutStepLapCounter += 1;
                        if (workoutStepLapCounter > 1 && lastLapTime > 0) {
                            var remainingStepTime = workoutStepDurationTime
                                - (timer - workoutPrevStepCompleteTime).toFloat() / 1000.0;
                            if (remainingStepTime < 0.0) {
                                remainingStepTime = 0.0;
                            }
                            var lapsLeft = Math.ceil(
                                remainingStepTime.toFloat() / lastLapTime.toFloat()
                            ).toNumber();
                            workoutStepLapsLeft = lapsLeft < 0 ? 0 : lapsLeft;
                        }
                    }
                } else if (elapsed - distanceAtMark >= config.getMaxLapDistance()) {
                    markLocation = null;
                    workoutStepLapCounter = 0;
                    workoutStepLapsLeft = 0;
                }
            }
        }
    }

    function onWorkoutStepComplete() as Void {
        completedWorkoutSteps += 1;
        isMultiStepWorkout = true;
        var activityInfo = Activity.getActivityInfo();
        if (activityInfo != null && activityInfo.timerTime != null) {
            workoutPrevStepCompleteTime = activityInfo.timerTime as Lang.Number;
            workoutStepDurationTime = 0.0;
            workoutStepLapCounter = 0;
            workoutStepLapsLeft = 0;
        }
    }

    function onTimerStop() as Void {
        if (getApp().getConfig().getFieldReset()) {
            lapCounter = 0;
            markLocation = null;
            distanceAtMark = 0.0;
            timeAtMark = 0;
            lastLapTime = 0;
            workoutStepLapCounter = 0;
            workoutStepLapsLeft = 0;
            workoutStepDurationTime = 0.0;
            workoutPrevStepCompleteTime = 0;
            completedWorkoutSteps = 0;
            isMultiStepWorkout = false;
        }
    }

    function onUpdate(dc as Graphics.Dc) as Void {
        var width = dc.getWidth();
        var height = dc.getHeight();
        var backgroundColor = getBackgroundColor();
        var foregroundColor = backgroundColor == Graphics.COLOR_BLACK
            ? Graphics.COLOR_WHITE
            : Graphics.COLOR_BLACK;
        var obscurityFlags = getObscurityFlags();
        var obscuresTop = (obscurityFlags & WatchUi.DataField.OBSCURE_TOP) != 0;
        var obscuresBottom = (obscurityFlags & WatchUi.DataField.OBSCURE_BOTTOM) != 0;
        var obscuresLeft = (obscurityFlags & WatchUi.DataField.OBSCURE_LEFT) != 0;
        var obscuresRight = (obscurityFlags & WatchUi.DataField.OBSCURE_RIGHT) != 0;
        var config = getApp().getConfig();
        var showLapsLeft = config.getLapsLeft()
            && workoutStepLapsLeft > 0
            && System.getClockTime().sec % 5 <= 2;
        var frameColor = config.getFrameColor();
        var title = config.getDefaultTag();

        if (showLapsLeft) {
            title = isMultiStepWorkout
                ? config.getDoneTag() + "/" + config.getLeftTag()
                : config.getLeftTag();
        }

        var topMargin = 0;
        var bottomMargin = 0;
        if (obscuresTop) {
            topMargin = (height * 0.12).toNumber();
            if (topMargin > 14) {
                topMargin = 14;
            }
        }
        if (obscuresBottom) {
            bottomMargin = (height * 0.12).toNumber();
            if (bottomMargin > 14) {
                bottomMargin = 14;
            }
        }
        var usableHeight = height - topMargin - bottomMargin;

        var leftMargin = 5;
        var rightMargin = 5;
        if ((obscuresTop || obscuresBottom) && !obscuresLeft && !obscuresRight) {
            leftMargin = (width * 0.16).toNumber();
            rightMargin = (width * 0.16).toNumber();
        } else {
            if (obscuresLeft) {
                leftMargin = width / 8;
            }
            if (obscuresRight) {
                rightMargin = width / 8;
            }
        }
        var contentWidth = width - leftMargin - rightMargin;
        var leftInset = leftMargin;
        var contentCenterX = leftInset + contentWidth / 2;

        dc.setColor(backgroundColor, backgroundColor);
        dc.clear();
        dc.setColor(foregroundColor, backgroundColor);

        var intervalLayout = showLapsLeft && isMultiStepWorkout;
        var firstValue = lapCounter;
        var secondValue = workoutStepLapsLeft;
        var hasSecondValue = false;
        var firstValueBoxed = false;
        var secondValueBoxed = false;
        if (showLapsLeft) {
            if (intervalLayout) {
                firstValue = workoutStepLapCounter;
                hasSecondValue = true;
                secondValueBoxed = true;
            } else {
                firstValue = workoutStepLapsLeft;
                firstValueBoxed = true;
            }
        }

        var separatorText = intervalLayout ? config.getSeparatorTag() : "";
        var firstValueWidth = intervalLayout ? contentWidth : contentWidth - 4;
        var minimumValueHeight = getEffectiveFontHeight(dc, Graphics.FONT_MEDIUM)
            + (firstValueBoxed ? 6 : 0);
        if (hasSecondValue) {
            var secondMinimumHeight = getEffectiveFontHeight(dc, Graphics.FONT_MEDIUM)
                + (secondValueBoxed ? 6 : 0);
            if (secondMinimumHeight > minimumValueHeight) {
                minimumValueHeight = secondMinimumHeight;
            }
        }

        var showLabel = getEffectiveFontHeight(dc, Graphics.FONT_XTINY)
            + minimumValueHeight <= usableHeight;
        var labelFont = Graphics.FONT_SMALL;
        if (width < 140 || height < 100) {
            labelFont = Graphics.FONT_XTINY;
        } else if (width < 200 || height < 150) {
            labelFont = Graphics.FONT_TINY;
        }
        if (dc.getTextWidthInPixels(title, labelFont) > contentWidth - 4) {
            labelFont = Graphics.FONT_XTINY;
        }

        var labelHeight = dc.getFontHeight(labelFont);
        if (showLabel
                && getEffectiveFontHeight(dc, labelFont) + minimumValueHeight > usableHeight) {
            labelFont = Graphics.FONT_XTINY;
            labelHeight = dc.getFontHeight(labelFont);
        }

        var valueAreaTop = topMargin;
        var valueAreaHeight = usableHeight;
        var firstFont = Graphics.FONT_MEDIUM;
        var secondFont = Graphics.FONT_MEDIUM;
        if (showLabel) {
            valueAreaTop = topMargin + labelHeight;
            valueAreaHeight = height - bottomMargin - valueAreaTop;
        }

        firstFont = getDisplayValueFont(
            dc,
            firstValue.toString(),
            secondValue.toString(),
            separatorText,
            firstValueWidth,
            valueAreaHeight,
            intervalLayout,
            firstValueBoxed
        );
        if (intervalLayout) {
            secondFont = firstFont;
        }

        if (showLabel) {
            var smallestValueFontHeight = getEffectiveFontHeight(dc, firstFont);
            if (hasSecondValue
                    && getEffectiveFontHeight(dc, secondFont) < smallestValueFontHeight) {
                smallestValueFontHeight = getEffectiveFontHeight(dc, secondFont);
            }
            if (getEffectiveFontHeight(dc, labelFont) > smallestValueFontHeight) {
                labelFont = Graphics.FONT_XTINY;
                labelHeight = dc.getFontHeight(labelFont);
                if (getEffectiveFontHeight(dc, labelFont) > smallestValueFontHeight) {
                    showLabel = false;
                }
            }
        }

        if (showLabel) {
            valueAreaTop = topMargin + labelHeight;
            valueAreaHeight = height - bottomMargin - valueAreaTop;
        } else {
            valueAreaTop = topMargin;
            valueAreaHeight = usableHeight;
        }

        firstFont = getDisplayValueFont(
            dc,
            firstValue.toString(),
            secondValue.toString(),
            separatorText,
            firstValueWidth,
            valueAreaHeight,
            intervalLayout,
            firstValueBoxed
        );
        if (intervalLayout) {
            secondFont = firstFont;
        }

        if (showLabel) {
            var finalSmallestValueFontHeight = getEffectiveFontHeight(dc, firstFont);
            if (hasSecondValue
                    && getEffectiveFontHeight(dc, secondFont) < finalSmallestValueFontHeight) {
                finalSmallestValueFontHeight = getEffectiveFontHeight(dc, secondFont);
            }
            if (getEffectiveFontHeight(dc, labelFont) > finalSmallestValueFontHeight) {
                showLabel = false;
                valueAreaTop = topMargin;
                valueAreaHeight = usableHeight;
                firstFont = getDisplayValueFont(
                    dc,
                    firstValue.toString(),
                    secondValue.toString(),
                    separatorText,
                    firstValueWidth,
                    valueAreaHeight,
                    intervalLayout,
                    firstValueBoxed
                );
                if (intervalLayout) {
                    secondFont = firstFont;
                }
            }
        }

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
                firstValue,
                config.getSeparatorTag(),
                secondValue,
                contentWidth,
                contentCenterX,
                valueCenterY,
                firstFont,
                frameColor
            );
        } else {
            drawLapValue(
                dc,
                firstValue,
                contentCenterX,
                valueCenterY,
                firstFont,
                firstValueBoxed,
                frameColor
            );
        }
    }

    function getDisplayValueFont(
        dc as Graphics.Dc,
        firstText as Lang.String,
        secondText as Lang.String,
        separatorText as Lang.String,
        maxWidth as Lang.Number,
        maxHeight as Lang.Number,
        intervalLayout as Lang.Boolean,
        firstBoxed as Lang.Boolean
    ) as Graphics.FontType {
        if (intervalLayout) {
            return getIntervalValueFont(
                dc,
                firstText,
                separatorText,
                secondText,
                maxWidth,
                maxHeight
            );
        }

        return getValueFont(dc, firstText, maxWidth, maxHeight, firstBoxed);
    }

    function getValueFont(
        dc as Graphics.Dc,
        text as Lang.String,
        maxWidth as Lang.Number,
        maxHeight as Lang.Number,
        boxed as Lang.Boolean
    ) as Graphics.FontType {
        var frameSize = boxed ? 6 : 0;
        var font = Graphics.FONT_NUMBER_THAI_HOT;
        if (dc.getTextWidthInPixels(text, font) + frameSize + 4 > maxWidth
                || getEffectiveFontHeight(dc, font) + frameSize > maxHeight) {
            font = Graphics.FONT_NUMBER_HOT;
        }
        if (dc.getTextWidthInPixels(text, font) + frameSize + 4 > maxWidth
                || getEffectiveFontHeight(dc, font) + frameSize > maxHeight) {
            font = Graphics.FONT_NUMBER_MEDIUM;
        }
        if (dc.getTextWidthInPixels(text, font) + frameSize + 4 > maxWidth
                || getEffectiveFontHeight(dc, font) + frameSize > maxHeight) {
            font = Graphics.FONT_NUMBER_MILD;
        }
        if (dc.getTextWidthInPixels(text, font) + frameSize + 4 > maxWidth
                || getEffectiveFontHeight(dc, font) + frameSize > maxHeight) {
            font = Graphics.FONT_LARGE;
        }
        if (dc.getTextWidthInPixels(text, font) + frameSize + 4 > maxWidth
                || getEffectiveFontHeight(dc, font) + frameSize > maxHeight) {
            font = Graphics.FONT_MEDIUM;
        }
        return font;
    }

    function getIntervalValueFont(
        dc as Graphics.Dc,
        doneText as Lang.String,
        separatorText as Lang.String,
        leftText as Lang.String,
        maxWidth as Lang.Number,
        maxHeight as Lang.Number
    ) as Graphics.FontType {
        var font = Graphics.FONT_NUMBER_THAI_HOT;
        if (!intervalLayoutFits(
                dc,
                doneText,
                separatorText,
                leftText,
                font,
                maxWidth,
                maxHeight
            )) {
            font = Graphics.FONT_NUMBER_HOT;
        }
        if (!intervalLayoutFits(
                dc,
                doneText,
                separatorText,
                leftText,
                font,
                maxWidth,
                maxHeight
            )) {
            font = Graphics.FONT_NUMBER_MEDIUM;
        }
        if (!intervalLayoutFits(
                dc,
                doneText,
                separatorText,
                leftText,
                font,
                maxWidth,
                maxHeight
            )) {
            font = Graphics.FONT_NUMBER_MILD;
        }
        if (!intervalLayoutFits(
                dc,
                doneText,
                separatorText,
                leftText,
                font,
                maxWidth,
                maxHeight
            )) {
            font = Graphics.FONT_LARGE;
        }
        if (!intervalLayoutFits(
                dc,
                doneText,
                separatorText,
                leftText,
                font,
                maxWidth,
                maxHeight
            )) {
            font = Graphics.FONT_MEDIUM;
        }
        return font;
    }

    function intervalLayoutFits(
        dc as Graphics.Dc,
        doneText as Lang.String,
        separatorText as Lang.String,
        leftText as Lang.String,
        valueFont as Graphics.FontType,
        maxWidth as Lang.Number,
        maxHeight as Lang.Number
    ) as Lang.Boolean {
        var hasSeparator = separatorText.length() > 0;
        var frameSize = 6;
        var valueHeight = getEffectiveFontHeight(dc, valueFont) + frameSize;
        if (!hasSeparator) {
            var maxElementWidth = maxWidth / 2 - 2;
            var doneWidth = dc.getTextWidthInPixels(doneText, valueFont) + 4;
            var leftWidth = dc.getTextWidthInPixels(leftText, valueFont)
                + frameSize + 4;
            return doneWidth <= maxElementWidth
                && leftWidth <= maxElementWidth
                && valueHeight <= maxHeight;
        }

        var gap = 6;
        var separatorWidth = 0;
        var separatorHeight = 0;
        var separatorFont = getSeparatorFont(valueFont);
        separatorWidth = dc.getTextWidthInPixels(separatorText, separatorFont);
        separatorHeight = getEffectiveFontHeight(dc, separatorFont);
        var widthBetweenValues = gap + separatorWidth + gap;
        var totalWidth = dc.getTextWidthInPixels(doneText, valueFont)
            + widthBetweenValues
            + dc.getTextWidthInPixels(leftText, valueFont)
            + frameSize
            + 4;
        return totalWidth <= maxWidth
            && valueHeight <= maxHeight
            && separatorHeight <= maxHeight;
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
            return (fontHeight * 0.70).toNumber();
        }
        if (font == Graphics.FONT_LARGE
                || font == Graphics.FONT_MEDIUM
                || font == Graphics.FONT_SMALL
                || font == Graphics.FONT_TINY
                || font == Graphics.FONT_XTINY) {
            return (fontHeight * 0.80).toNumber();
        }
        return fontHeight;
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
        doneValue as Lang.Number,
        separatorText as Lang.String,
        leftValue as Lang.Number,
        contentWidth as Lang.Number,
        centerX as Lang.Number,
        centerY as Lang.Number,
        valueFont as Graphics.FontType,
        frameColor as Graphics.ColorType
    ) as Void {
        var doneText = doneValue.toString();
        var leftText = leftValue.toString();
        var hasSeparator = separatorText.length() > 0;
        if (!hasSeparator) {
            var pairDoneWidth = dc.getTextWidthInPixels(doneText, valueFont);
            var pairFrameWidth = dc.getTextWidthInPixels(leftText, valueFont) + 6;
            var pairGap = ((contentWidth - pairDoneWidth - pairFrameWidth) / 3).toNumber();
            var maxPairGap = (dc.getFontHeight(valueFont) * 0.7).toNumber();
            if (maxPairGap > 48) {
                maxPairGap = 48;
            }
            if (pairGap > maxPairGap) {
                pairGap = maxPairGap;
            }
            if (pairGap < 8) {
                pairGap = 8;
            }
            var pairWidth = pairDoneWidth + pairGap + pairFrameWidth;
            var pairLeft = centerX - pairWidth / 2;
            var pairDoneCenterX = pairLeft + pairDoneWidth / 2;
            var pairLeftCenterX = pairLeft + pairDoneWidth + pairGap
                + pairFrameWidth / 2;

            drawLapValue(
                dc,
                doneValue,
                pairDoneCenterX,
                centerY,
                valueFont,
                false,
                frameColor
            );
            drawLapValue(
                dc,
                leftValue,
                pairLeftCenterX,
                centerY,
                valueFont,
                true,
                frameColor
            );
            return;
        }

        var doneWidth = dc.getTextWidthInPixels(doneText, valueFont);
        var separatorFont = getSeparatorFont(valueFont);
        var separatorWidth = dc.getTextWidthInPixels(separatorText, separatorFont);
        var leftWidth = dc.getTextWidthInPixels(leftText, valueFont);
        var frameWidth = leftWidth + 6;
        var gap = 6;
        var totalWidth = doneWidth + gap + separatorWidth + gap + frameWidth;
        var groupLeft = centerX - totalWidth / 2;
        var doneCenterX = groupLeft + doneWidth / 2;
        var separatorCenterX = groupLeft + doneWidth + gap + separatorWidth / 2;
        var leftCenterX = groupLeft + doneWidth + gap + separatorWidth
            + gap + frameWidth / 2;
        var textBackgroundColor = getBackgroundColor();
        var textColor = textBackgroundColor == Graphics.COLOR_BLACK
            ? Graphics.COLOR_WHITE
            : Graphics.COLOR_BLACK;

        drawLapValue(
            dc,
            doneValue,
            doneCenterX,
            centerY,
            valueFont,
            false,
            frameColor
        );
        dc.setColor(textColor, Graphics.COLOR_TRANSPARENT);
        dc.drawText(
            separatorCenterX,
            centerY,
            separatorFont,
            separatorText,
            Graphics.TEXT_JUSTIFY_CENTER | Graphics.TEXT_JUSTIFY_VCENTER
        );
        drawLapValue(
            dc,
            leftValue,
            leftCenterX,
            centerY,
            valueFont,
            true,
            frameColor
        );
    }

    function drawLapValue(
        dc as Graphics.Dc,
        value as Lang.Number,
        centerX as Lang.Number,
        centerY as Lang.Number,
        font as Graphics.FontType,
        boxed as Lang.Boolean,
        frameColor as Graphics.ColorType
    ) as Void {
        var text = value.toString();
        var padding = boxed ? 3 : 0;
        var textWidth = dc.getTextWidthInPixels(text, font);
        var textHeight = getEffectiveFontHeight(dc, font);
        var textBackgroundColor = getBackgroundColor();
        var textColor = textBackgroundColor == Graphics.COLOR_BLACK
            ? Graphics.COLOR_WHITE
            : Graphics.COLOR_BLACK;
        if (boxed) {
            dc.setColor(frameColor, Graphics.COLOR_TRANSPARENT);
            dc.setPenWidth(2);
            dc.drawRectangle(
                centerX - textWidth / 2 - padding,
                centerY - textHeight / 2 - padding,
                textWidth + padding * 2,
                textHeight + padding * 2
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

    function distanceBetween(pos1 as Position.Location, pos2 as Position.Location) as Lang.Number {
        var p1 = pos1.toRadians();
        var p2 = pos2.toRadians();
        var dLat = (p2[0]-p1[0]);
        var dLon = (p2[1]-p1[1]);
        var sinLat = Math.sin(dLat / 2);
        var sinLon = Math.sin(dLon / 2);
        var a = sinLat * sinLat
            + sinLon * sinLon * Math.cos(p1[0]) * Math.cos(p2[0]);
        a = a > 1.0 ? 1.0 : a;
        var c = 6371000 * 2 * Math.atan2(Math.sqrt(a), Math.sqrt(1.0 - a));
        return c.toNumber();
    }
}