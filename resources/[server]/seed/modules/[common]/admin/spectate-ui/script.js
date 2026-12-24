/*
 * @SEED_LICENSE_HEADER
 * Copyright (c) 2025 SEED Project. All rights reserved.
 * 
 * This software is proprietary and confidential.
 * Unauthorized copying of this file, via any medium is strictly prohibited.
 * Use is subject to license terms and written authorization from SLANTING STUDIOS.
*/

$(function () {
    let visible = false

    window.addEventListener("message", event => {
        const data = event.data;

        if (data.action === "showPassengers") {
            const vehiclePassengersContainer = $('#vehicle-passengers-container');
            vehiclePassengersContainer.stop(false, true);

            if (data.state === true) {
                visible = true
                vehiclePassengersContainer.css('display', 'flex');
                vehiclePassengersContainer.empty();

                for (let i = 0; i <= data.seats.length - 1; i++) {
                    const seatData = data.seats[i]
                    const btnSeat = $('<button></button>')
                        .addClass('seat')
                        .attr('id', 'seat-' + i)
                        .append(
                            $('<p></p>').text(`Siège ${seatData.seatIndex + 2}`), $('<br>'),
                            $('<p></p>').text(seatData.passengerName), $('<br>'),
                            $('<p></p>').text(`ID: ${seatData.passengerServerId}`)
                        )
                        .click(function() {
                            $(this).html('<div class="spinner-container"><div class="spinner"></div></div>');

                            window.postMessage({ action: 'selectPassenger', passengerServerId: seatData.passengerServerId })
                        });

                    vehiclePassengersContainer.append(btnSeat);
                }

                vehiclePassengersContainer.animate({
                    bottom: "25%",
                    opacity: "1.0"
                }, 400);
            } else {
                visible = false
                vehiclePassengersContainer.animate({
                    bottom: "-50%",
                    opacity: "0.0"
                }, 400, () => vehiclePassengersContainer.css('display', 'none'));
            }
        }
    });

    window.addEventListener('keydown', function(e) {
        if (e.key === "Escape" || e.keyCode === 27) {
            if (visible === true) {
                visible = false
                window.postMessage({ action: 'hideUI'})
            }
        }
    });
});